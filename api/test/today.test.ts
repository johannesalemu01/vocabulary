import express from 'express';
import request from 'supertest';
import { describe, expect, it, vi } from 'vitest';
import { errorHandler } from '../src/api/middleware/error-handler.js';
import { wordsRouter } from '../src/api/routes/words.js';
import { DbCallBudget } from '../src/lib/budget.js';
import { BudgetExceededError } from '../src/lib/errors.js';
import { createLogger } from '../src/lib/logger.js';
import type { Db } from '../src/lib/prisma.js';
import { DailyWordJob, type DailyJobDeps } from '../src/services/daily-word-job.js';
import type { AudioStorage } from '../src/storage/storage.js';

const logger = createLogger({ level: 'silent', pretty: false });
const storage = { publicUrl: (key: string) => `https://media.test/${key}` } as unknown as AudioStorage;

function wordRow(word: string, date: string) {
  return {
    id: `id-${word}`,
    word,
    date: new Date(`${date}T00:00:00Z`),
    partOfSpeech: 'verb',
    phonetic: null,
    definitions: [{ text: 'meaning', partOfSpeech: 'verb', source: 'SEED' }],
    examples: [],
    synonyms: [],
    antonyms: [],
    stems: [],
    audioKey: null,
    sources: ['SEED'],
    createdAt: new Date(),
    updatedAt: new Date(),
  };
}

describe('GET /words/today', () => {
  function app(rows: ReturnType<typeof wordRow>[], ensureToday?: () => Promise<void>) {
    const db = {
      word: {
        findUnique: async ({ where }: { where: { date: Date } }) =>
          rows.find((row) => row.date.getTime() === where.date.getTime()) ?? null,
        findFirst: async () => [...rows].sort((a, b) => b.date.getTime() - a.date.getTime())[0] ?? null,
      },
    } as unknown as Db;
    const server = express();
    server.use(
      '/words',
      wordsRouter({ db, storage, now: () => new Date('2026-12-17T08:00:00Z'), ...(ensureToday ? { ensureToday } : {}) }),
    );
    server.use(errorHandler(logger));
    return server;
  }

  it("creates today's word on demand when the scheduled run was missed", async () => {
    const rows = [wordRow('assuage', '2026-12-15')];
    const ensureToday = vi.fn(async () => {
      rows.push(wordRow('ephemeral', '2026-12-17'));
    });
    const response = await request(app(rows, ensureToday)).get('/words/today');
    expect(ensureToday).toHaveBeenCalledOnce();
    expect(response.body.data).toMatchObject({ word: 'ephemeral', date: '2026-12-17' });
  });

  it("serves the latest word when today's can't be created", async () => {
    const response = await request(app([wordRow('assuage', '2026-12-15')], async () => {})).get('/words/today');
    expect(response.body.data).toMatchObject({ word: 'assuage', date: '2026-12-15' });
  });

  it("doesn't run the job when today's word exists", async () => {
    const ensureToday = vi.fn(async () => {});
    await request(app([wordRow('ephemeral', '2026-12-17')], ensureToday)).get('/words/today');
    expect(ensureToday).not.toHaveBeenCalled();
  });
});

describe('DailyWordJob.ensureToday', () => {
  function job(now: { value: number }) {
    const deps = { logger, now: () => new Date(now.value) } as unknown as DailyJobDeps;
    return new DailyWordJob(deps);
  }

  it('shares one run between requests that arrive together', async () => {
    const instance = job({ value: Date.now() });
    let finish: () => void = () => {};
    const run = vi
      .spyOn(instance, 'run')
      .mockImplementation(() => new Promise((resolve) => (finish = () => resolve({ status: 'locked', date: 'x' }))));
    const first = instance.ensureToday(1_000);
    const second = instance.ensureToday(1_000);
    finish();
    await Promise.all([first, second]);
    expect(run).toHaveBeenCalledOnce();
    expect(run).toHaveBeenCalledWith({ trigger: 'REQUEST' });
  });

  it('stops waiting after the time limit while the run continues', async () => {
    const instance = job({ value: Date.now() });
    vi.spyOn(instance, 'run').mockImplementation(() => new Promise(() => {}));
    const started = Date.now();
    await instance.ensureToday(20);
    expect(Date.now() - started).toBeLessThan(1_000);
  });

  it('waits 10 minutes after a failure before trying again', async () => {
    const now = { value: Date.parse('2026-12-17T08:00:00Z') };
    const instance = job(now);
    const run = vi.spyOn(instance, 'run').mockRejectedValue(new Error('providers down'));
    await instance.ensureToday(1_000);
    now.value += 5 * 60_000;
    await instance.ensureToday(1_000);
    expect(run).toHaveBeenCalledTimes(1);
    now.value += 6 * 60_000;
    await instance.ensureToday(1_000);
    expect(run).toHaveBeenCalledTimes(2);
  });
});

describe('DbCallBudget pools', () => {
  it("counts dictionary lookups separately from the daily job's calls", async () => {
    const rows: { provider: string; day: Date; pool: string; calls: number }[] = [];
    const tx = {
      apiUsage: {
        findMany: async ({ where }: { where: { day: Date; pool: string } }) =>
          rows.filter((row) => row.pool === where.pool && row.day.getTime() === where.day.getTime()),
        upsert: async ({ create }: { create: { provider: string; day: Date; pool: string } }) => {
          const row = rows.find(
            (r) => r.provider === create.provider && r.pool === create.pool && r.day.getTime() === create.day.getTime(),
          );
          if (row) row.calls++;
          else rows.push({ ...create, calls: 1 });
        },
      },
    };
    const db = { $transaction: async (fn: (t: typeof tx) => Promise<void>) => fn(tx) } as unknown as Db;
    const limits = { totalPerDay: 2, wordnikPerDay: 2, merriamWebsterPerDay: 2, freeDictionaryPerDay: 2 };
    const now = () => new Date('2026-12-17T08:00:00Z');
    const lookups = new DbCallBudget(db, limits, 'lookup', now);
    const daily = new DbCallBudget(db, limits, 'daily', now);

    await lookups.consume('MW_LEARNERS');
    await lookups.consume('MW_LEARNERS');
    await expect(lookups.consume('MW_LEARNERS')).rejects.toBeInstanceOf(BudgetExceededError);
    // The job's allowance is untouched by the searches above.
    await expect(daily.consume('MW_LEARNERS')).resolves.toBeUndefined();
  });
});

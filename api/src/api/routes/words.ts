import { Router } from 'express';
import { z } from 'zod';
import type { Prisma } from '../../generated/prisma/client.js';
import { parseIsoDate, utcDay } from '../../lib/dates.js';
import { AppError } from '../../lib/errors.js';
import type { Db } from '../../lib/prisma.js';
import type { AudioStorage } from '../../storage/storage.js';
import { toQuestionDto, toWordDto } from '../../services/word-dto.js';
import { parseInput } from '../middleware/validate.js';

const isoDate = z.string().transform((value, ctx) => {
  const date = parseIsoDate(value);
  if (!date) {
    ctx.addIssue({ code: 'custom', message: 'Expected a valid date in YYYY-MM-DD format' });
    return z.NEVER;
  }
  return date;
});

const archiveQuery = z.object({
  page: z.coerce.number().int().min(1).max(10_000).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  q: z.string().trim().max(50).optional(),
});

const idParam = z.object({ id: z.string().min(1).max(40) });

export function wordsRouter(deps: {
  db: Db;
  storage: AudioStorage;
  now: () => Date;
  /** Creates today's word if it's missing; absent when the daily job is disabled on this server. */
  ensureToday?: () => Promise<void>;
}): Router {
  const { db, storage, now, ensureToday } = deps;
  const router = Router();

  router.get('/today', async (_req, res) => {
    const today = utcDay(now());
    let word = await db.word.findUnique({ where: { date: today } });
    if (!word && ensureToday) {
      await ensureToday();
      word = await db.word.findUnique({ where: { date: today } });
    }
    // If today's word still isn't ready, serve the most recent one; its `date` tells the client.
    word ??= await db.word.findFirst({ where: { date: { lte: today } }, orderBy: { date: 'desc' } });
    if (!word) throw AppError.notFound('No word has been published yet');
    res.json({ data: toWordDto(word, storage) });
  });

  router.get('/', async (req, res) => {
    const { page, limit, q } = parseInput(archiveQuery, req.query);
    const where: Prisma.WordWhereInput = {
      date: { lte: utcDay(now()) },
      ...(q
        ? { OR: [{ word: { contains: q, mode: 'insensitive' } }, { synonyms: { has: q.toLowerCase() } }] }
        : {}),
    };
    const [total, words] = await Promise.all([
      db.word.count({ where }),
      db.word.findMany({ where, orderBy: { date: 'desc' }, skip: (page - 1) * limit, take: limit }),
    ]);
    res.json({
      data: words.map((word) => toWordDto(word, storage)),
      pagination: { page, limit, total, totalPages: Math.max(1, Math.ceil(total / limit)) },
    });
  });

  router.get('/:date', async (req, res) => {
    const { date } = parseInput(z.object({ date: isoDate }), req.params);
    if (date > utcDay(now())) throw AppError.notFound('No word for a future date');
    const word = await db.word.findUnique({ where: { date } });
    if (!word) throw AppError.notFound(`No word for ${req.params.date}`);
    res.json({ data: toWordDto(word, storage) });
  });

  router.get('/:id/quiz', async (req, res) => {
    const { id } = parseInput(idParam, req.params);
    const word = await db.word.findUnique({
      where: { id },
      include: { questions: { orderBy: { position: 'asc' } } },
    });
    if (!word) throw AppError.notFound('Word not found');
    res.json({
      data: {
        word: toWordDto(word, storage),
        questions: word.questions.map((question) => toQuestionDto(question, word, storage)),
      },
    });
  });

  return router;
}

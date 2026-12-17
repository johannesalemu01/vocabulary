import express from 'express';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { errorHandler } from '../src/api/middleware/error-handler.js';
import { dictionaryRouter } from '../src/api/routes/dictionary.js';
import type { ProviderLexeme } from '../src/domain/types.js';
import { BudgetExceededError } from '../src/lib/errors.js';
import { createLogger } from '../src/lib/logger.js';
import type { Db } from '../src/lib/prisma.js';
import type { FreeDictionaryClient } from '../src/providers/free-dictionary/client.js';
import type { MerriamWebsterClient } from '../src/providers/merriam-webster/client.js';
import { mwSuggestions } from '../src/providers/merriam-webster/normalize.js';
import { Dictionary, normalizeTerm } from '../src/services/dictionary.js';
import type { AudioStorage } from '../src/storage/storage.js';

const logger = createLogger({ level: 'silent', pretty: false });
const storage = { publicUrl: (key: string) => `https://media.test/${key}` } as unknown as AudioStorage;

function lexeme(overrides: Partial<ProviderLexeme> = {}): ProviderLexeme {
  return {
    source: 'MW_LEARNERS',
    word: 'serene',
    partOfSpeech: 'adjective',
    phonetic: '/səˈriːn/',
    definitions: [{ text: 'calm and peaceful', partOfSpeech: 'adjective', source: 'MW_LEARNERS' }],
    examples: ['The lake was serene at dawn.'],
    synonyms: [],
    antonyms: [],
    stems: ['serene'],
    audioUrl: 'https://media.merriam-webster.com/audio/prons/en/us/mp3/s/seren01.mp3',
    ...overrides,
  };
}

type MwResult = { lexeme: ProviderLexeme | null; suggestions: string[] } | Error;

function setup(options: {
  featured?: Record<string, unknown> | null;
  learners?: MwResult | null;
  collegiate?: MwResult | null;
  free?: ProviderLexeme | null | Error;
}) {
  const calls: string[] = [];
  const db = { word: { findFirst: async () => options.featured ?? null } } as unknown as Db;
  const byDictionary = { learners: options.learners, collegiate: options.collegiate };
  const merriamWebster = {
    isEnabled: (dictionary: 'learners' | 'collegiate') => byDictionary[dictionary] !== null && byDictionary[dictionary] !== undefined,
    lookupWithSuggestions: async (dictionary: 'learners' | 'collegiate') => {
      calls.push(dictionary);
      const result = byDictionary[dictionary];
      if (result instanceof Error) throw result;
      return result ?? { lexeme: null, suggestions: [] };
    },
  } as unknown as MerriamWebsterClient;
  const freeDictionary = {
    lookup: async () => {
      calls.push('free');
      if (options.free instanceof Error) throw options.free;
      return options.free ?? null;
    },
  } as unknown as FreeDictionaryClient;
  const dictionary = new Dictionary({ db, merriamWebster, freeDictionary, storage, logger });
  return { dictionary, calls };
}

describe('normalizeTerm', () => {
  it('cleans up what people type', () => {
    expect(normalizeTerm('  Serene ')).toBe('serene');
    expect(normalizeTerm('ice   cream')).toBe('ice cream');
    expect(normalizeTerm('don’t')).toBe("don't");
    expect(normalizeTerm('well-being')).toBe('well-being');
    expect(normalizeTerm('café')).toBe('café');
  });

  it('rejects things that are not words', () => {
    for (const bad of ['', '   ', '42', 'a/b', "'quote", '-dash', 'drop;table', 'x'.repeat(41)]) {
      expect(normalizeTerm(bad), bad).toBeNull();
    }
  });
});

describe('mwSuggestions', () => {
  it('returns MW spelling suggestions and ignores normal entries', () => {
    expect(mwSuggestions(['assuage', 'assuaged', 'Assuage', 'assauge'], 'assauge')).toEqual(['assuage', 'assuaged']);
    expect(mwSuggestions([{ meta: { id: 'serene' } }], 'serene')).toEqual([]);
    expect(mwSuggestions(null, 'x')).toEqual([]);
  });
});

describe('Dictionary.lookup', () => {
  it('answers a past word of the day from the database without calling providers', async () => {
    const { dictionary, calls } = setup({
      featured: {
        id: 'w1',
        word: 'assuage',
        date: new Date('2026-12-15T00:00:00Z'),
        partOfSpeech: 'verb',
        phonetic: null,
        definitions: [{ text: 'to make less severe', partOfSpeech: 'verb', source: 'MW_LEARNERS' }],
        examples: [],
        synonyms: ['ease'],
        antonyms: [],
        audioKey: 'audio/2026-12-15-assuage.mp3',
        sources: ['MW_LEARNERS', 'SEED'],
      },
      learners: { lexeme: lexeme(), suggestions: [] },
    });
    const result = await dictionary.lookup('assuage');
    expect(calls).toEqual([]);
    expect(result).toMatchObject({
      status: 'found',
      entry: {
        word: 'assuage',
        audioUrl: 'https://media.test/audio/2026-12-15-assuage.mp3',
        featured: { date: '2026-12-15', wordId: 'w1' },
      },
    });
  });

  it('merges Merriam-Webster with the Free Dictionary', async () => {
    const { dictionary, calls } = setup({
      learners: { lexeme: lexeme(), suggestions: [] },
      collegiate: { lexeme: null, suggestions: [] },
      free: lexeme({ source: 'FREE_DICTIONARY', synonyms: ['calm', 'tranquil'], audioUrl: null }),
    });
    const result = await dictionary.lookup('serene');
    expect(calls).toContain('learners');
    expect(calls).not.toContain('collegiate');
    expect(result.status).toBe('found');
    if (result.status !== 'found') return;
    expect(result.entry.synonyms).toEqual(['calm', 'tranquil']);
    expect(result.entry.audioUrl).toContain('merriam-webster.com');
    expect(result.entry.sources).toEqual(['MW_LEARNERS', 'FREE_DICTIONARY']);
    expect(result.entry.featured).toBeNull();
  });

  it("falls back to Collegiate when Learner's doesn't know the word", async () => {
    const { dictionary } = setup({
      learners: { lexeme: null, suggestions: ['sereneness'] },
      collegiate: { lexeme: lexeme({ source: 'MW_COLLEGIATE' }), suggestions: [] },
    });
    expect((await dictionary.lookup('serene')).status).toBe('found');
  });

  it('returns spelling suggestions when nobody knows the word', async () => {
    const { dictionary } = setup({
      learners: { lexeme: null, suggestions: ['assuage', 'assuaged'] },
      collegiate: { lexeme: null, suggestions: ['assuage', 'assay'] },
      free: null,
    });
    expect(await dictionary.lookup('assauge')).toEqual({
      status: 'not_found',
      suggestions: ['assuage', 'assuaged', 'assay'],
    });
  });

  it('says unavailable, not "no such word", when the providers fail', async () => {
    const { dictionary } = setup({
      learners: new BudgetExceededError('MW_LEARNERS'),
      collegiate: new Error('timeout'),
      free: null,
    });
    expect(await dictionary.lookup('serene')).toEqual({ status: 'unavailable' });
  });

  it('trusts the Free Dictionary when Merriam-Webster is not configured', async () => {
    const { dictionary } = setup({ free: null });
    expect(await dictionary.lookup('qwzx')).toEqual({ status: 'not_found', suggestions: [] });
  });
});

describe('GET /dictionary/:term', () => {
  function app(options: Parameters<typeof setup>[0]) {
    const server = express();
    server.use('/dictionary', dictionaryRouter({ dictionary: setup(options).dictionary }));
    server.use(errorHandler(logger));
    return server;
  }

  it('returns the entry', async () => {
    const response = await request(app({ learners: { lexeme: lexeme(), suggestions: [] } })).get('/dictionary/Serene');
    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject({ word: 'serene', partOfSpeech: 'adjective' });
  });

  it('returns 404 with suggestions', async () => {
    const response = await request(app({ learners: { lexeme: null, suggestions: ['assuage'] } })).get(
      '/dictionary/assauge',
    );
    expect(response.status).toBe(404);
    expect(response.body.error).toMatchObject({ code: 'NOT_FOUND', suggestions: ['assuage'] });
  });

  it('returns 503 when the providers are down', async () => {
    const response = await request(app({ learners: new Error('down') })).get('/dictionary/serene');
    expect(response.status).toBe(503);
  });

  it('rejects input that is not a word', async () => {
    const response = await request(app({})).get('/dictionary/12345');
    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });
});

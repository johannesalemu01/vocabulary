import type { Env } from './config/env.js';
import { DbCallBudget } from './lib/budget.js';
import { ExternalHttpClient } from './lib/http-client.js';
import { createLogger, type Logger } from './lib/logger.js';
import { createPrisma, type Db } from './lib/prisma.js';
import { FreeDictionaryClient } from './providers/free-dictionary/client.js';
import { MerriamWebsterClient } from './providers/merriam-webster/client.js';
import { ProviderCache } from './providers/provider-cache.js';
import { WordnikClient } from './providers/wordnik/client.js';
import { DailyWordJob } from './services/daily-word-job.js';
import { createStorage, LocalDiskStorage, type AudioStorage } from './storage/index.js';

export interface Container {
  env: Env;
  logger: Logger;
  db: Db;
  storage: AudioStorage;
  job: DailyWordJob;
}

/** Wires every dependency from config. The only place that knows about concrete implementations. */
export function createContainer(env: Env): Container {
  const logger = createLogger({ level: env.LOG_LEVEL, pretty: env.NODE_ENV === 'development' });
  const db = createPrisma(env.DATABASE_URL);
  const storage = createStorage(env);

  const http = new ExternalHttpClient({
    budget: new DbCallBudget(db, {
      totalPerDay: env.BUDGET_TOTAL_PER_DAY,
      wordnikPerDay: env.BUDGET_WORDNIK_PER_DAY,
      merriamWebsterPerDay: env.BUDGET_MW_PER_DAY,
      freeDictionaryPerDay: env.BUDGET_FREE_DICTIONARY_PER_DAY,
    }),
    logger: logger.child({ component: 'http' }),
    timeoutMs: env.HTTP_TIMEOUT_MS,
    maxRetries: env.HTTP_MAX_RETRIES,
  });
  const cache = new ProviderCache(db);

  const job = new DailyWordJob({
    db,
    http,
    wordnik: env.WORDNIK_API_KEY ? new WordnikClient(http, env.WORDNIK_API_KEY) : null,
    merriamWebster: new MerriamWebsterClient(http, cache, {
      learners: env.MW_LEARNERS_API_KEY,
      collegiate: env.MW_COLLEGIATE_API_KEY,
    }),
    freeDictionary: new FreeDictionaryClient(http, cache),
    storage,
    logger,
  });

  return { env, logger, db, storage, job };
}

export function localMediaDir(storage: AudioStorage): string | null {
  return storage instanceof LocalDiskStorage ? storage.rootDir : null;
}

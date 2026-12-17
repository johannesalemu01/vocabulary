import cors from 'cors';
import express, { type Express } from 'express';
import helmet from 'helmet';
import { pinoHttp } from 'pino-http';
import type { Logger } from '../lib/logger.js';
import type { Db } from '../lib/prisma.js';
import type { DailyWordJob } from '../services/daily-word-job.js';
import type { Dictionary } from '../services/dictionary.js';
import type { AudioStorage } from '../storage/storage.js';
import { errorHandler, notFoundHandler } from './middleware/error-handler.js';
import { apiRateLimit } from './middleware/rate-limit.js';
import { adminRouter } from './routes/admin.js';
import { dictionaryRouter } from './routes/dictionary.js';
import { healthRouter } from './routes/health.js';
import { quizRouter } from './routes/quiz.js';
import { wordsRouter } from './routes/words.js';

export interface AppDeps {
  db: Db;
  storage: AudioStorage;
  job: DailyWordJob;
  dictionary: Dictionary;
  /** Create today's word when the app asks for it before the scheduled run has. */
  generateOnDemand: boolean;
  logger: Logger;
  adminToken: string | undefined;
  corsOrigins: string[];
  rateLimit: { windowMs: number; limit: number };
  /** Stricter limit for dictionary searches, which can cost external calls. */
  lookupRateLimit: { windowMs: number; limit: number };
  trustProxy: number;
  /** Directory to serve under /media when using local-disk storage. */
  localMediaDir: string | null;
  version: string;
  now?: () => Date;
}

export function createApp(deps: AppDeps): Express {
  const now = deps.now ?? (() => new Date());
  const app = express();

  app.disable('x-powered-by');
  // Needed behind Render/Railway proxies so rate limiting sees real client IPs.
  app.set('trust proxy', deps.trustProxy);

  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use(
    cors({
      // Mobile apps send no Origin header; browsers must be on the allow-list.
      origin: (origin, callback) => callback(null, !origin || deps.corsOrigins.includes(origin)),
      methods: ['GET', 'POST'],
    }),
  );
  app.use(express.json({ limit: '10kb' }));
  app.use(pinoHttp({ logger: deps.logger, autoLogging: { ignore: (req) => req.url === '/api/v1/health' } }));

  if (deps.localMediaDir) {
    app.use('/media', express.static(deps.localMediaDir, { immutable: true, maxAge: '365d', fallthrough: false }));
  }

  const api = express.Router();
  api.use('/health', healthRouter({ db: deps.db, version: deps.version }));
  api.use('/admin', adminRouter({ job: deps.job, adminToken: deps.adminToken }));
  api.use(apiRateLimit(deps.rateLimit));
  api.use(
    '/words',
    wordsRouter({
      db: deps.db,
      storage: deps.storage,
      now,
      ...(deps.generateOnDemand ? { ensureToday: () => deps.job.ensureToday() } : {}),
    }),
  );
  api.use('/dictionary', apiRateLimit(deps.lookupRateLimit), dictionaryRouter({ dictionary: deps.dictionary }));
  api.use('/quiz', quizRouter({ db: deps.db, storage: deps.storage, now }));

  app.use('/api/v1', api);
  app.use(notFoundHandler);
  app.use(errorHandler(deps.logger));
  return app;
}

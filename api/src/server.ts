import { createApp } from './api/app.js';
import { loadEnv } from './config/env.js';
import { createContainer, localMediaDir } from './container.js';
import { utcDay } from './lib/dates.js';
import { startScheduler } from './scheduler.js';

const VERSION = process.env.npm_package_version ?? '0.1.0';

async function main(): Promise<void> {
  const env = loadEnv();
  const { logger, db, storage, job, dictionary } = createContainer(env);

  const app = createApp({
    db,
    storage,
    job,
    dictionary,
    generateOnDemand: env.DAILY_JOB_ENABLED,
    logger,
    adminToken: env.ADMIN_TOKEN,
    corsOrigins: env.CORS_ORIGINS,
    rateLimit: { windowMs: env.RATE_LIMIT_WINDOW_MS, limit: env.RATE_LIMIT_MAX },
    lookupRateLimit: { windowMs: env.RATE_LIMIT_WINDOW_MS, limit: env.LOOKUP_RATE_LIMIT_MAX },
    trustProxy: env.TRUST_PROXY,
    localMediaDir: localMediaDir(storage),
    version: VERSION,
  });

  const server = app.listen(env.PORT, () => logger.info({ port: env.PORT }, 'WordDaily API listening'));
  const task = env.DAILY_JOB_ENABLED ? startScheduler(job, env.DAILY_JOB_CRON, logger) : null;

  // Catch up if the server was down at the scheduled time (e.g. a free-tier host that sleeps).
  if (env.DAILY_JOB_ENABLED && env.RUN_CATCH_UP_ON_BOOT) {
    void (async () => {
      try {
        const existing = await db.word.findUnique({ where: { date: utcDay() }, select: { id: true } });
        if (!existing) await job.run({ trigger: 'STARTUP' });
      } catch (error) {
        logger.error({ err: error instanceof Error ? error.message : String(error) }, 'catch-up run failed');
      }
    })();
  }

  const shutdown = (signal: string) => {
    logger.info({ signal }, 'shutting down');
    void task?.stop();
    server.close(() => {
      void db.$disconnect().finally(() => process.exit(0));
    });
    setTimeout(() => process.exit(1), 10_000).unref();
  };
  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

main().catch((error: unknown) => {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
});

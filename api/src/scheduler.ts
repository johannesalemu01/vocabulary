import cron, { type ScheduledTask } from 'node-cron';
import type { Logger } from './lib/logger.js';
import type { DailyWordJob } from './services/daily-word-job.js';

/** Runs the daily job on a UTC cron schedule (default 00:05 UTC). */
export function startScheduler(job: DailyWordJob, expression: string, logger: Logger): ScheduledTask {
  if (!cron.validate(expression)) throw new Error(`Invalid DAILY_JOB_CRON expression: ${expression}`);

  const task = cron.schedule(
    expression,
    async () => {
      try {
        await job.run({ trigger: 'CRON' });
      } catch (error) {
        logger.error({ err: error instanceof Error ? error.message : String(error) }, 'scheduled daily job failed');
      }
    },
    { name: 'daily-word', timezone: 'UTC', noOverlap: true },
  );
  logger.info({ cron: expression, timezone: 'UTC' }, 'daily job scheduled');
  return task;
}

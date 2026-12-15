/**
 * Runs the daily job once from the command line.
 *   npm run job:run                       # today (UTC), skips if it already exists
 *   npm run job:run -- --force            # rebuild today's word
 *   npm run job:run -- --date 2026-12-14  # a specific day
 */
import { parseArgs } from 'node:util';
import { loadEnv } from '../config/env.js';
import { createContainer } from '../container.js';
import { parseIsoDate } from '../lib/dates.js';

const { values } = parseArgs({
  options: { force: { type: 'boolean', default: false }, date: { type: 'string' } },
});

const date = values.date ? parseIsoDate(values.date) : undefined;
if (date === null) {
  console.error('--date must be YYYY-MM-DD');
  process.exit(1);
}

const { job, db, logger } = createContainer(loadEnv());
try {
  const outcome = await job.run({ trigger: 'CLI', force: values.force ?? false, ...(date ? { date } : {}) });
  logger.info(outcome, 'job outcome');
  console.log(JSON.stringify(outcome, null, 2));
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
} finally {
  await db.$disconnect();
}

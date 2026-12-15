import { Router } from 'express';
import { z } from 'zod';
import { parseIsoDate } from '../../lib/dates.js';
import { AppError } from '../../lib/errors.js';
import type { DailyWordJob } from '../../services/daily-word-job.js';
import { requireAdmin } from '../middleware/admin-auth.js';
import { apiRateLimit } from '../middleware/rate-limit.js';
import { parseInput } from '../middleware/validate.js';

const refreshBody = z
  .object({
    force: z.boolean().default(false),
    date: z.string().optional(),
  })
  .default({ force: false });

export function adminRouter(deps: { job: DailyWordJob; adminToken: string | undefined }): Router {
  const router = Router();
  router.use(apiRateLimit({ windowMs: 60_000, limit: 5 }));
  router.use(requireAdmin(deps.adminToken));

  router.post('/refresh-today', async (req, res) => {
    const body = parseInput(refreshBody, req.body ?? {});
    const date = body.date ? parseIsoDate(body.date) : undefined;
    if (date === null) throw AppError.badRequest('Invalid request', [{ path: 'date', message: 'Expected YYYY-MM-DD' }]);

    const outcome = await deps.job.run({ trigger: 'ADMIN', force: body.force, ...(date ? { date } : {}) });
    if (outcome.status === 'locked') {
      throw new AppError(409, 'CONFLICT', 'The daily job is already running; try again in a minute');
    }
    res.status(outcome.status === 'exists' ? 200 : 201).json({ data: outcome });
  });

  return router;
}

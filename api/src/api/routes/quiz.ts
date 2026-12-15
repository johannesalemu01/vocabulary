import { Router } from 'express';
import { z } from 'zod';
import { utcDay } from '../../lib/dates.js';
import type { Db } from '../../lib/prisma.js';
import type { AudioStorage } from '../../storage/storage.js';
import { buildReviewQuiz } from '../../services/quiz/review.js';
import { parseInput } from '../middleware/validate.js';

const reviewQuery = z.object({
  days: z.coerce.number().int().min(1).max(30).default(7),
  limit: z.coerce.number().int().min(1).max(20).default(10),
});

export function quizRouter(deps: { db: Db; storage: AudioStorage; now: () => Date }): Router {
  const router = Router();

  router.get('/review', async (req, res) => {
    const { days, limit } = parseInput(reviewQuery, req.query);
    const review = await buildReviewQuiz(deps.db, deps.storage, { today: utcDay(deps.now()), days, limit });
    res.json({ data: review });
  });

  return router;
}

import { rateLimit } from 'express-rate-limit';
import { errorBody } from '../../lib/errors.js';

export function apiRateLimit(options: { windowMs: number; limit: number }) {
  return rateLimit({
    windowMs: options.windowMs,
    limit: options.limit,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    handler: (_req, res) => {
      res.status(429).json(errorBody('RATE_LIMITED', 'Too many requests, please slow down'));
    },
  });
}

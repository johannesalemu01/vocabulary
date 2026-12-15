import { Router } from 'express';
import type { Db } from '../../lib/prisma.js';

export function healthRouter(deps: { db: Db; version: string }): Router {
  const router = Router();

  router.get('/', async (_req, res) => {
    let database: 'ok' | 'unreachable' = 'ok';
    try {
      await deps.db.$queryRaw`SELECT 1`;
    } catch {
      database = 'unreachable';
    }
    res.status(database === 'ok' ? 200 : 503).json({
      data: { status: database === 'ok' ? 'ok' : 'degraded', database, version: deps.version, time: new Date().toISOString() },
    });
  });

  return router;
}

import { randomUUID } from 'node:crypto';
import { Prisma } from '../generated/prisma/client.js';
import type { Db } from '../lib/prisma.js';

export type LockResult<T> = { acquired: false } | { acquired: true; result: T };

/**
 * Row-based mutex with a TTL. Unlike Postgres session advisory locks, this works through
 * Neon's transaction-mode pooler, and a crashed holder's lock expires on its own.
 */
export async function withJobLock<T>(db: Db, name: string, ttlMs: number, fn: () => Promise<T>): Promise<LockResult<T>> {
  const holder = randomUUID();
  const lockedUntil = new Date(Date.now() + ttlMs);

  let acquired = false;
  try {
    await db.jobLock.create({ data: { name, holder, lockedUntil } });
    acquired = true;
  } catch (error) {
    if (!(error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002')) throw error;
    const taken = await db.jobLock.updateMany({
      where: { name, lockedUntil: { lt: new Date() } },
      data: { holder, lockedUntil },
    });
    acquired = taken.count === 1;
  }
  if (!acquired) return { acquired: false };

  try {
    return { acquired: true, result: await fn() };
  } finally {
    await db.jobLock.deleteMany({ where: { name, holder } });
  }
}

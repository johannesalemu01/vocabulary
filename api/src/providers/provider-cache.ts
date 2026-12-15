import type { Prisma } from '../generated/prisma/client.js';
import type { Provider } from '../generated/prisma/enums.js';
import type { JsonResponse } from '../lib/http-client.js';
import type { Db } from '../lib/prisma.js';

export interface CachedResponse<T> {
  status: number;
  payload: T | null;
  fromCache: boolean;
}

/**
 * Stores raw responses keyed by provider/resource/key so the same lookup never hits the
 * network twice. Only use it for providers whose terms allow caching (MW, Free Dictionary).
 */
export class ProviderCache {
  constructor(private readonly db: Db) {}

  async getOrFetch<T>(
    provider: Provider,
    resource: string,
    key: string,
    fetcher: () => Promise<JsonResponse<T>>,
  ): Promise<CachedResponse<T>> {
    const normalizedKey = key.trim().toLowerCase();
    const where = { provider_resource_key: { provider, resource, key: normalizedKey } };

    const hit = await this.db.providerCache.findUnique({ where });
    if (hit) {
      const stored = hit.payload as { body?: T | null } | null;
      return { status: hit.status, payload: stored?.body ?? null, fromCache: true };
    }

    const response = await fetcher();
    // Wrapped so a null body (e.g. a 404) can still be stored in a non-null JSON column.
    const payload = { body: response.body ?? null } as Prisma.InputJsonValue;
    await this.db.providerCache.upsert({
      where,
      create: { provider, resource, key: normalizedKey, status: response.status, payload },
      update: { status: response.status, payload, fetchedAt: new Date() },
    });
    return { status: response.status, payload: response.body, fromCache: false };
  }
}

import type { Provider } from '../../generated/prisma/enums.js';
import type { ProviderLexeme } from '../../domain/types.js';
import type { ExternalHttpClient } from '../../lib/http-client.js';
import type { ProviderCache } from '../provider-cache.js';
import { normalizeMerriamWebster } from './normalize.js';
import type { MwDictionary } from './types.js';

const BASE_URL = 'https://www.dictionaryapi.com/api/v3/references';

const PROVIDER_FOR: Record<MwDictionary, Provider> = {
  learners: 'MW_LEARNERS',
  collegiate: 'MW_COLLEGIATE',
};

export interface MwKeys {
  learners?: string | undefined;
  collegiate?: string | undefined;
}

/** Merriam-Webster issues a separate key per dictionary; a dictionary without a key is skipped. */
export class MerriamWebsterClient {
  constructor(
    private readonly http: ExternalHttpClient,
    private readonly cache: ProviderCache,
    private readonly keys: MwKeys,
  ) {}

  isEnabled(dictionary: MwDictionary): boolean {
    return !!this.keys[dictionary];
  }

  async lookup(dictionary: MwDictionary, word: string): Promise<ProviderLexeme | null> {
    const key = this.keys[dictionary];
    if (!key) return null;
    const provider = PROVIDER_FOR[dictionary];
    const url = `${BASE_URL}/${dictionary}/json/${encodeURIComponent(word.toLowerCase())}?key=${encodeURIComponent(key)}`;

    const response = await this.cache.getOrFetch<unknown>(provider, 'entry', word, () =>
      this.http.getJson<unknown>(provider, url),
    );
    if (response.status !== 200) return null;
    return normalizeMerriamWebster(response.payload, word, provider);
  }
}

import type { ProviderLexeme } from '../../domain/types.js';
import type { ExternalHttpClient } from '../../lib/http-client.js';
import type { ProviderCache } from '../provider-cache.js';
import { normalizeFreeDictionary } from './normalize.js';

const BASE_URL = 'https://api.dictionaryapi.dev/api/v2/entries/en';

export class FreeDictionaryClient {
  constructor(
    private readonly http: ExternalHttpClient,
    private readonly cache: ProviderCache,
  ) {}

  async lookup(word: string): Promise<ProviderLexeme | null> {
    const url = `${BASE_URL}/${encodeURIComponent(word.toLowerCase())}`;
    const response = await this.cache.getOrFetch<unknown>('FREE_DICTIONARY', 'entry', word, () =>
      this.http.getJson<unknown>('FREE_DICTIONARY', url),
    );
    if (response.status !== 200) return null;
    return normalizeFreeDictionary(response.payload, word);
  }
}

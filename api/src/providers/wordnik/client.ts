import { toIsoDate } from '../../lib/dates.js';
import type { ExternalHttpClient } from '../../lib/http-client.js';
import { normalizeRandomWords, normalizeWordOfTheDay, toWordnikPartOfSpeech } from './normalize.js';

const BASE_URL = 'https://api.wordnik.com/v4';

export interface RandomWordsQuery {
  partOfSpeech: string | null;
  minLength: number;
  maxLength: number;
  limit: number;
}

/** Wordnik is used only to pick words (never to store its definitions or examples). */
export class WordnikClient {
  constructor(
    private readonly http: ExternalHttpClient,
    private readonly apiKey: string,
  ) {}

  async wordOfTheDay(day: Date): Promise<string | null> {
    const url = `${BASE_URL}/words.json/wordOfTheDay?date=${toIsoDate(day)}&api_key=${encodeURIComponent(this.apiKey)}`;
    const response = await this.http.getJson<unknown>('WORDNIK', url);
    return response.status === 200 ? normalizeWordOfTheDay(response.body) : null;
  }

  async randomWords(query: RandomWordsQuery): Promise<string[]> {
    const params = new URLSearchParams({
      hasDictionaryDef: 'true',
      minCorpusCount: '2000',
      minDictionaryCount: '3',
      minLength: String(query.minLength),
      maxLength: String(query.maxLength),
      limit: String(query.limit),
      api_key: this.apiKey,
    });
    const pos = toWordnikPartOfSpeech(query.partOfSpeech);
    if (pos) params.set('includePartOfSpeech', pos);

    const response = await this.http.getJson<unknown>('WORDNIK', `${BASE_URL}/words.json/randomWords?${params}`);
    return response.status === 200 ? normalizeRandomWords(response.body) : [];
  }
}

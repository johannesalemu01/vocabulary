import type { Word } from '../generated/prisma/client.js';
import type { Definition, Provider, ProviderLexeme } from '../domain/types.js';
import { toIsoDate, utcDay } from '../lib/dates.js';
import { BudgetExceededError } from '../lib/errors.js';
import type { Logger } from '../lib/logger.js';
import type { Db } from '../lib/prisma.js';
import type { FreeDictionaryClient } from '../providers/free-dictionary/client.js';
import type { MerriamWebsterClient } from '../providers/merriam-webster/client.js';
import type { AudioStorage } from '../storage/storage.js';
import { mergeLexemes } from './enrichment.js';
import { parseDefinitions } from './word-dto.js';

const MAX_TERM_LENGTH = 40;
const MAX_SUGGESTIONS = 6;
// Letters (any language, so "café" works), then letters, spaces, hyphens or apostrophes.
const TERM_PATTERN = /^\p{L}[\p{L}' -]*$/u;

/** Public API shape of a dictionary result. Mirrors WordDto, minus the word-of-the-day fields. */
export interface DictionaryEntryDto {
  word: string;
  partOfSpeech: string | null;
  phonetic: string | null;
  definitions: Definition[];
  examples: string[];
  synonyms: string[];
  antonyms: string[];
  audioUrl: string | null;
  sources: Provider[];
  links: { wordnik: string | null };
  /** Set when the word has been a word of the day, so the app can link to that day and its quiz. */
  featured: { date: string; wordId: string } | null;
}

export type LookupResult =
  | { status: 'found'; entry: DictionaryEntryDto }
  | { status: 'not_found'; suggestions: string[] }
  /** Every provider failed (outage, timeout or today's lookup budget used up), so we can't tell. */
  | { status: 'unavailable' };

export interface DictionaryDeps {
  db: Db;
  merriamWebster: MerriamWebsterClient;
  freeDictionary: FreeDictionaryClient;
  storage: AudioStorage;
  logger: Logger;
  now?: () => Date;
}

/** Trims, collapses spaces, straightens apostrophes and lowercases; null if it isn't a plausible word. */
export function normalizeTerm(raw: string): string | null {
  const term = raw.replace(/[‘’]/g, "'").replace(/\s+/g, ' ').trim().toLowerCase();
  if (term.length === 0 || term.length > MAX_TERM_LENGTH || !TERM_PATTERN.test(term)) return null;
  return term;
}

type ProviderState = 'disabled' | 'responded' | 'failed';

export class Dictionary {
  constructor(private readonly deps: DictionaryDeps) {}

  /** `term` must already be normalized with [normalizeTerm]. */
  async lookup(term: string): Promise<LookupResult> {
    const featured = await this.featuredWord(term);
    if (featured) return { status: 'found', entry: this.fromFeatured(featured) };

    const [mw, free] = await Promise.all([this.lookupMerriamWebster(term), this.lookupFreeDictionary(term)]);
    const lexemes = [mw.lexeme, free.lexeme].filter((lexeme): lexeme is ProviderLexeme => lexeme !== null);
    const merged = mergeLexemes(term, lexemes);
    this.deps.logger.info({ term, found: merged !== null, mw: mw.state, free: free.state }, 'dictionary lookup');

    if (merged) {
      return {
        status: 'found',
        entry: {
          word: merged.word,
          partOfSpeech: merged.partOfSpeech,
          phonetic: merged.phonetic,
          definitions: merged.definitions,
          examples: merged.examples,
          synonyms: merged.synonyms,
          antonyms: merged.antonyms,
          // Provider URLs are stable public links; only words of the day are re-hosted.
          audioUrl: merged.audioSourceUrl,
          sources: merged.sources,
          links: { wordnik: null },
          featured: null,
        },
      };
    }

    // Merriam-Webster is the authority when it answered; the Free Dictionary only when MW isn't set up.
    if (mw.state === 'responded') return { status: 'not_found', suggestions: mw.suggestions.slice(0, MAX_SUGGESTIONS) };
    if (mw.state === 'disabled' && free.state === 'responded') return { status: 'not_found', suggestions: [] };
    return { status: 'unavailable' };
  }

  private async featuredWord(term: string): Promise<Word | null> {
    const today = utcDay((this.deps.now ?? (() => new Date()))());
    return this.deps.db.word.findFirst({
      where: { word: { equals: term, mode: 'insensitive' }, date: { lte: today } },
      orderBy: { date: 'desc' },
    });
  }

  private fromFeatured(word: Word): DictionaryEntryDto {
    return {
      word: word.word,
      partOfSpeech: word.partOfSpeech,
      phonetic: word.phonetic,
      definitions: parseDefinitions(word.definitions),
      examples: word.examples,
      synonyms: word.synonyms,
      antonyms: word.antonyms,
      audioUrl: word.audioKey ? this.deps.storage.publicUrl(word.audioKey) : null,
      sources: word.sources,
      links: {
        wordnik: word.sources.includes('WORDNIK') ? `https://www.wordnik.com/words/${encodeURIComponent(word.word)}` : null,
      },
      featured: { date: toIsoDate(word.date), wordId: word.id },
    };
  }

  /** Learner's first (clearer definitions), then Collegiate (bigger vocabulary). */
  private async lookupMerriamWebster(
    term: string,
  ): Promise<{ lexeme: ProviderLexeme | null; suggestions: string[]; state: ProviderState }> {
    const { merriamWebster } = this.deps;
    const suggestions: string[] = [];
    let state: ProviderState = 'disabled';

    for (const dictionary of ['learners', 'collegiate'] as const) {
      if (!merriamWebster.isEnabled(dictionary)) continue;
      try {
        const result = await merriamWebster.lookupWithSuggestions(dictionary, term);
        state = 'responded';
        if (result.lexeme) return { lexeme: result.lexeme, suggestions: [], state };
        for (const suggestion of result.suggestions) {
          if (!suggestions.some((existing) => existing.toLowerCase() === suggestion.toLowerCase())) {
            suggestions.push(suggestion);
          }
        }
      } catch (error) {
        if (state === 'disabled') state = 'failed';
        this.logFailure(dictionary === 'learners' ? 'MW_LEARNERS' : 'MW_COLLEGIATE', error);
      }
    }
    return { lexeme: null, suggestions, state };
  }

  private async lookupFreeDictionary(term: string): Promise<{ lexeme: ProviderLexeme | null; state: ProviderState }> {
    try {
      return { lexeme: await this.deps.freeDictionary.lookup(term), state: 'responded' };
    } catch (error) {
      this.logFailure('FREE_DICTIONARY', error);
      return { lexeme: null, state: 'failed' };
    }
  }

  private logFailure(provider: Provider, error: unknown): void {
    const level = error instanceof BudgetExceededError ? 'warn' : 'error';
    this.deps.logger[level](
      { provider, err: error instanceof Error ? error.message : String(error) },
      'dictionary provider lookup failed',
    );
  }
}

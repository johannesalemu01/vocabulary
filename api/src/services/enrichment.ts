import type { Provider } from '../generated/prisma/enums.js';
import type { EnrichedWord, ProviderLexeme } from '../domain/types.js';
import { BudgetExceededError } from '../lib/errors.js';
import type { Logger } from '../lib/logger.js';
import { uniqueCaseInsensitive } from '../lib/text.js';
import type { FreeDictionaryClient } from '../providers/free-dictionary/client.js';
import type { MerriamWebsterClient } from '../providers/merriam-webster/client.js';
import { generateInflections } from './quiz/inflections.js';

const MAX_EXAMPLES = 3;
const MAX_SYNONYMS = 8;
const MAX_ANTONYMS = 6;

export interface EnrichmentDeps {
  merriamWebster: MerriamWebsterClient;
  freeDictionary: FreeDictionaryClient;
  logger: Logger;
}

/** Runs one provider lookup; a failure (timeout, budget, bad response) becomes "no data" plus a log line. */
async function attempt(
  label: string,
  logger: Logger,
  lookup: () => Promise<ProviderLexeme | null>,
): Promise<ProviderLexeme | null> {
  try {
    return await lookup();
  } catch (error) {
    const level = error instanceof BudgetExceededError ? 'warn' : 'error';
    logger[level]({ provider: label, err: error instanceof Error ? error.message : String(error) }, 'lookup failed');
    return null;
  }
}

function containsForm(sentence: string, forms: string[]): boolean {
  const lower = sentence.toLowerCase();
  return forms.some((form) => lower.includes(form));
}

/** Merges provider results: the first lexeme with definitions is primary; others fill the gaps. */
export function mergeLexemes(word: string, lexemes: ProviderLexeme[]): EnrichedWord | null {
  const primary = lexemes.find((lexeme) => lexeme.definitions.length > 0);
  if (!primary) return null;

  const stems = uniqueCaseInsensitive([
    word,
    ...lexemes.flatMap((lexeme) => lexeme.stems),
    ...generateInflections(word),
  ]).map((stem) => stem.toLowerCase());

  const allExamples = uniqueCaseInsensitive([primary, ...lexemes.filter((l) => l !== primary)].flatMap((l) => l.examples));
  const examples = [
    ...allExamples.filter((sentence) => containsForm(sentence, stems)),
    ...allExamples.filter((sentence) => !containsForm(sentence, stems)),
  ].slice(0, MAX_EXAMPLES);

  const withAudio = [primary, ...lexemes].find((lexeme) => lexeme.audioUrl);
  // Every provider that returned data may surface in the result, so all of them are credited.
  const sources = [...new Set<Provider>(lexemes.map((lexeme) => lexeme.source))];

  return {
    word,
    partOfSpeech: primary.partOfSpeech ?? lexemes.find((l) => l.partOfSpeech)?.partOfSpeech ?? null,
    phonetic: primary.phonetic ?? lexemes.find((l) => l.phonetic)?.phonetic ?? null,
    definitions: primary.definitions,
    examples,
    synonyms: uniqueCaseInsensitive(lexemes.flatMap((l) => l.synonyms)).slice(0, MAX_SYNONYMS),
    antonyms: uniqueCaseInsensitive(lexemes.flatMap((l) => l.antonyms)).slice(0, MAX_ANTONYMS),
    stems,
    audioSourceUrl: withAudio?.audioUrl ?? null,
    audioSource: withAudio?.source ?? null,
    sources,
  };
}

/**
 * Looks a word up in Merriam-Webster (Learner's, then Collegiate) and the Free Dictionary.
 * Free Dictionary is always consulted because it supplies synonyms/antonyms MW's free tier lacks.
 */
export async function enrichWord(word: string, deps: EnrichmentDeps): Promise<EnrichedWord | null> {
  const { merriamWebster, freeDictionary, logger } = deps;
  const lexemes: ProviderLexeme[] = [];

  const learners = await attempt('MW_LEARNERS', logger, () => merriamWebster.lookup('learners', word));
  if (learners) lexemes.push(learners);
  else {
    const collegiate = await attempt('MW_COLLEGIATE', logger, () => merriamWebster.lookup('collegiate', word));
    if (collegiate) lexemes.push(collegiate);
  }

  const free = await attempt('FREE_DICTIONARY', logger, () => freeDictionary.lookup(word));
  if (free) lexemes.push(free);

  const merged = mergeLexemes(word, lexemes);
  logger.info(
    { word, usable: merged !== null, sources: merged?.sources ?? [], definitions: merged?.definitions.length ?? 0 },
    'enrichment finished',
  );
  return merged;
}

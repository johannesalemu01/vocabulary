import { isPlainWord, uniqueCaseInsensitive } from '../../lib/text.js';
import type { WordnikRandomWord, WordnikWordOfTheDay } from './types.js';

/**
 * Wordnik's terms forbid storing its content, so from the word of the day we keep only
 * the headword itself; definitions and examples come from providers that allow storage.
 */
export function normalizeWordOfTheDay(raw: unknown): string | null {
  if (!raw || typeof raw !== 'object') return null;
  const word = (raw as WordnikWordOfTheDay).word?.trim();
  if (!word || !isPlainWord(word, { maxWords: 3 })) return null;
  // Proper nouns ("Pangaea") make poor vocabulary words; keep them only if fully lowercase-able.
  return word === word.toLowerCase() ? word : null;
}

export function normalizeRandomWords(raw: unknown): string[] {
  if (!Array.isArray(raw)) return [];
  const words = (raw as WordnikRandomWord[])
    .map((item) => item?.word?.trim() ?? '')
    .filter((word) => isPlainWord(word) && word === word.toLowerCase());
  return uniqueCaseInsensitive(words);
}

const WORDNIK_PARTS_OF_SPEECH: Record<string, string> = {
  noun: 'noun',
  verb: 'verb',
  adjective: 'adjective',
  adverb: 'adverb',
  pronoun: 'pronoun',
  preposition: 'preposition',
  conjunction: 'conjunction',
  interjection: 'interjection',
};

/** Maps our part-of-speech labels (e.g. "transitive verb") to Wordnik's includePartOfSpeech values. */
export function toWordnikPartOfSpeech(partOfSpeech: string | null): string | null {
  if (!partOfSpeech) return null;
  const lower = partOfSpeech.toLowerCase();
  const match = Object.keys(WORDNIK_PARTS_OF_SPEECH).find((pos) => lower.includes(pos));
  return match ? (WORDNIK_PARTS_OF_SPEECH[match] ?? null) : null;
}

import { escapeRegExp } from '../../lib/text.js';
import { generateInflections } from './inflections.js';

export const BLANK = '_____';

export interface BlankedSentence {
  prompt: string;
  /** The exact form that was removed, e.g. "obfuscated". */
  answer: string;
}

/**
 * Replaces every occurrence of the word (or any inflected form) with a blank.
 * Returns null if the sentence doesn't contain the word, so it can't make a fair question.
 */
export function blankSentence(sentence: string, word: string, stems: string[] = []): BlankedSentence | null {
  const forms = [...new Set([...stems, ...generateInflections(word), word].map((form) => form.toLowerCase().trim()))]
    .filter(Boolean)
    .sort((a, b) => b.length - a.length);
  if (forms.length === 0) return null;

  // Lookarounds instead of \b so multi-word stems and apostrophes behave.
  const pattern = new RegExp(`(?<![A-Za-z])(${forms.map(escapeRegExp).join('|')})(?![A-Za-z])`, 'gi');
  const first = pattern.exec(sentence);
  if (!first?.[1]) return null;

  pattern.lastIndex = 0;
  const prompt = sentence.replace(pattern, BLANK);
  return { prompt, answer: first[1].toLowerCase() };
}

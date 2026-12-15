import type { Rng } from '../../lib/random.js';
import { shuffle } from '../../lib/random.js';

/** Swaps that produce the misspellings people actually make. */
const SUBSTITUTIONS: Array<[RegExp, string]> = [
  [/ie/, 'ei'],
  [/ei/, 'ie'],
  [/ance$/, 'ence'],
  [/ence$/, 'ance'],
  [/ant$/, 'ent'],
  [/ent$/, 'ant'],
  [/able$/, 'ible'],
  [/ible$/, 'able'],
  [/tion$/, 'sion'],
  [/sion$/, 'tion'],
  [/ph/, 'f'],
  [/c(?=[ei])/, 's'],
  [/s(?=[ei])/, 'c'],
  [/y/, 'i'],
  [/ous$/, 'ious'],
  [/er$/, 'or'],
  [/or$/, 'er'],
  [/al$/, 'el'],
];

const VOWEL_SWAPS: Record<string, string[]> = {
  a: ['e', 'i'],
  e: ['a', 'i'],
  i: ['e', 'y'],
  o: ['u', 'a'],
  u: ['o'],
};

const DOUBLABLE = /[bcdfgklmnprstz]/;

function ruleBasedCandidates(word: string): string[] {
  return SUBSTITUTIONS.filter(([pattern]) => pattern.test(word)).map(([pattern, replacement]) =>
    word.replace(pattern, replacement),
  );
}

function structuralCandidates(word: string): string[] {
  const out: string[] = [];
  for (let i = 1; i < word.length; i++) {
    const char = word[i] ?? '';
    const prev = word[i - 1] ?? '';
    const next = word[i + 1] ?? '';
    if (char === prev && DOUBLABLE.test(char)) {
      out.push(word.slice(0, i) + word.slice(i + 1)); // "accommodate" → "acommodate"
    } else if (DOUBLABLE.test(char) && /[aeiou]/.test(prev) && /[aeiou]/.test(next)) {
      out.push(word.slice(0, i + 1) + char + word.slice(i + 1)); // "ephemeral" → "ephemmeral"
    }
  }
  // Interior vowel swaps only; the first letter stays so the options look alike.
  for (let i = 1; i < word.length - 1; i++) {
    for (const swap of VOWEL_SWAPS[word[i] ?? ''] ?? []) {
      out.push(word.slice(0, i) + swap + word.slice(i + 1));
    }
  }
  if (word.endsWith('e')) out.push(word.slice(0, -1));
  else if (/[^aeiouy]$/.test(word)) out.push(`${word}e`);
  return out;
}

/** Returns up to `count` distinct, plausible misspellings of `word` for the listen-and-choose question. */
export function generateMisspellings(word: string, count: number, rng: Rng): string[] {
  const base = word.toLowerCase();
  const valid = (candidate: string) => candidate !== base && candidate.length >= 3 && candidate[0] === base[0];

  const ruleBased = [...new Set(ruleBasedCandidates(base))].filter(valid);
  const structural = [...new Set(structuralCandidates(base))].filter(
    (candidate) => valid(candidate) && !ruleBased.includes(candidate),
  );
  return [...shuffle(ruleBased, rng), ...shuffle(structural, rng)].slice(0, count);
}

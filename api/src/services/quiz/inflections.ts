const VOWELS = 'aeiou';

function isConsonant(char: string | undefined): boolean {
  return !!char && /[a-z]/.test(char) && !VOWELS.includes(char);
}

/** Short words ending consonant-vowel-consonant double their final consonant ("stop" → "stopped"). */
function doublesFinalConsonant(word: string): boolean {
  const n = word.length;
  return (
    n >= 3 &&
    n <= 5 &&
    isConsonant(word[n - 1]) &&
    !'wxy'.includes(word[n - 1] ?? '') &&
    VOWELS.includes(word[n - 2] ?? '') &&
    isConsonant(word[n - 3])
  );
}

/** Applies an English suffix to a base word with the common spelling rules. */
export function applySuffix(base: string, suffix: string): string {
  if (!suffix) return base;
  const word = base.toLowerCase();
  const last = word.at(-1) ?? '';
  const beforeLast = word.at(-2);

  if (suffix === 's') {
    if (/(s|x|z|ch|sh)$/.test(word)) return `${word}es`;
    if (last === 'y' && isConsonant(beforeLast)) return `${word.slice(0, -1)}ies`;
    return `${word}s`;
  }
  if (suffix === 'ed' || suffix === 'er' || suffix === 'est') {
    if (last === 'e') return `${word}${suffix.slice(1)}`;
    if (last === 'y' && isConsonant(beforeLast)) return `${word.slice(0, -1)}i${suffix}`;
    if (doublesFinalConsonant(word)) return `${word}${last}${suffix}`;
    return `${word}${suffix}`;
  }
  if (suffix === 'ing') {
    if (word.endsWith('ie')) return `${word.slice(0, -2)}ying`;
    if (last === 'e' && !word.endsWith('ee')) return `${word.slice(0, -1)}ing`;
    if (doublesFinalConsonant(word)) return `${word}${last}ing`;
    return `${word}ing`;
  }
  if (suffix === 'ly') {
    if (word.endsWith('le')) return `${word.slice(0, -1)}y`;
    if (last === 'y' && isConsonant(beforeLast)) return `${word.slice(0, -1)}ily`;
    return `${word}ly`;
  }
  return `${word}${suffix}`;
}

/** Plausible inflected forms of a word; over-generation is harmless because forms only need to match text. */
export function generateInflections(word: string): string[] {
  const base = word.toLowerCase().trim();
  if (!/^[a-z]+$/.test(base)) return [base];
  return [...new Set([base, ...['s', 'ed', 'ing', 'er', 'est', 'ly'].map((suffix) => applySuffix(base, suffix))])];
}

/**
 * Given the base word and the form found in a sentence, inflects another word the same way so that
 * fill-in-the-blank distractors read grammatically ("ephemeral" → distractor as-is, "obfuscated" → "-ed").
 */
export function inflectLike(base: string, foundForm: string, other: string): string {
  const lowerBase = base.toLowerCase();
  const lowerFound = foundForm.toLowerCase();
  if (lowerFound === lowerBase) return other;
  for (const suffix of ['s', 'ed', 'ing', 'er', 'est', 'ly']) {
    if (applySuffix(lowerBase, suffix) === lowerFound) return applySuffix(other, suffix);
  }
  return other;
}

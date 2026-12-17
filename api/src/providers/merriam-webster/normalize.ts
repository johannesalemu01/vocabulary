import type { Provider } from '../../generated/prisma/enums.js';
import type { Definition, ProviderLexeme } from '../../domain/types.js';
import { cleanText, uniqueCaseInsensitive } from '../../lib/text.js';
import { mwAudioUrl } from './audio-url.js';
import { stripMwTokens } from './tokens.js';
import type { MwEntry, MwPronunciation } from './types.js';

const MAX_DEFINITIONS = 4;
const MAX_EXAMPLES = 4;

function isEntry(value: unknown): value is MwEntry {
  return (
    typeof value === 'object' &&
    value !== null &&
    typeof (value as MwEntry).meta === 'object' &&
    typeof (value as MwEntry).meta?.id === 'string'
  );
}

/** "ephemeral:1" → "ephemeral"; MW marks homographs with a ":n" suffix. */
function headwordOf(entry: MwEntry): string {
  return entry.meta.id.replace(/:\d+$/, '').toLowerCase();
}

function matchesWord(entry: MwEntry, word: string): boolean {
  const target = word.toLowerCase();
  if (headwordOf(entry) === target) return true;
  return entry.meta.stems?.some((stem) => stem.toLowerCase() === target) ?? false;
}

function formatPhonetic(pr: MwPronunciation): string | null {
  if (pr.ipa) return `/${pr.ipa.trim()}/`;
  if (pr.mw) return `\\${pr.mw.trim()}\\`;
  return null;
}

/**
 * Learner's examples carry inline meaning hints such as "[=soothe, calm, ease]" or {gloss}…{/gloss}.
 * They would give away quiz answers, so examples drop them.
 */
function stripGlosses(text: string): string {
  return text.replace(/\s*\{gloss\}.*?\{\/gloss\}/g, '').replace(/\s*\[=[^\]]*\]/g, '');
}

/** Collects verbal illustrations ("vis") anywhere inside an entry's nested `def` structure. */
function collectIllustrations(node: unknown, out: string[]): void {
  if (!Array.isArray(node)) {
    if (node && typeof node === 'object') {
      for (const value of Object.values(node)) collectIllustrations(value, out);
    }
    return;
  }
  if (node[0] === 'vis' && Array.isArray(node[1])) {
    for (const vis of node[1] as Array<{ t?: unknown }>) {
      if (typeof vis?.t === 'string') out.push(stripMwTokens(stripGlosses(vis.t)));
    }
    return;
  }
  for (const child of node) collectIllustrations(child, out);
}

/** Prefer full sentences that contain the word; MW also has short phrases like "an ephemeral pleasure". */
function rankExamples(examples: string[], forms: string[]): string[] {
  const lowerForms = forms.map((form) => form.toLowerCase());
  const score = (sentence: string): number => {
    const lower = sentence.toLowerCase();
    let points = 0;
    if (lowerForms.some((form) => lower.includes(form))) points += 4;
    if (/[.!?”]$/.test(sentence)) points += 2;
    if (/^[A-Z“]/.test(sentence)) points += 1;
    if (sentence.length >= 25 && sentence.length <= 160) points += 2;
    return points;
  };
  return [...examples].sort((a, b) => score(b) - score(a));
}

/**
 * Normalizes a Merriam-Webster (Learner's or Collegiate) response.
 * Returns null when the word isn't found — MW then returns an array of suggestion strings,
 * or an empty array — or when no usable, non-offensive entry matches the word.
 */
export function normalizeMerriamWebster(raw: unknown, word: string, source: Provider): ProviderLexeme | null {
  if (!Array.isArray(raw) || raw.length === 0 || !raw.every(isEntry)) return null;

  const entries = raw.filter((entry) => matchesWord(entry, word) && !entry.meta.offensive);
  const exact = entries.filter((entry) => headwordOf(entry) === word.toLowerCase());
  const relevant = exact.length > 0 ? exact : entries;
  const primary = relevant[0];
  if (!primary) return null;

  const definitions: Definition[] = [];
  for (const entry of relevant) {
    for (const text of entry.shortdef ?? []) {
      const cleaned = stripMwTokens(text);
      if (cleaned.length < 3) continue;
      definitions.push({ text: cleaned, partOfSpeech: entry.fl ?? null, source });
      if (definitions.length >= MAX_DEFINITIONS) break;
    }
    if (definitions.length >= MAX_DEFINITIONS) break;
  }
  if (definitions.length === 0) return null;

  const stems = uniqueCaseInsensitive([word, ...relevant.flatMap((entry) => entry.meta.stems ?? [])]).map((stem) =>
    stem.toLowerCase(),
  );

  const illustrations: string[] = [];
  for (const entry of relevant) collectIllustrations(entry.def, illustrations);
  const examples = rankExamples(uniqueCaseInsensitive(illustrations.filter((text) => text.length > 3)), stems).slice(
    0,
    MAX_EXAMPLES,
  );

  const pronunciations = relevant.flatMap((entry) => entry.hwi?.prs ?? []);
  const phonetic = pronunciations.map(formatPhonetic).find((value): value is string => value !== null) ?? null;
  const audioFile = pronunciations.map((pr) => pr.sound?.audio).find((audio): audio is string => !!audio);

  return {
    source,
    word: cleanText(word),
    partOfSpeech: primary.fl ?? null,
    phonetic,
    definitions,
    examples,
    synonyms: [],
    antonyms: [],
    stems,
    audioUrl: audioFile ? mwAudioUrl(audioFile) : null,
  };
}

const MAX_SUGGESTIONS = 6;

/**
 * When MW doesn't know a word it returns similar spellings as plain strings
 * (e.g. "assauge" → ["assuage", ...]). Returns them, or [] for a normal entry response.
 */
export function mwSuggestions(raw: unknown, word: string): string[] {
  if (!Array.isArray(raw)) return [];
  const target = word.toLowerCase();
  return uniqueCaseInsensitive(
    raw.filter((item): item is string => typeof item === 'string').map((item) => item.trim()),
  )
    .filter((item) => item.length > 0 && item.toLowerCase() !== target)
    .slice(0, MAX_SUGGESTIONS);
}

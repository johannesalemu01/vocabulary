import type { Definition, ProviderLexeme } from '../../domain/types.js';
import { cleanText, isPlainWord, uniqueCaseInsensitive } from '../../lib/text.js';
import type { FreeDictionaryEntry } from './types.js';

const MAX_DEFINITIONS = 4;
const MAX_EXAMPLES = 4;
const MAX_RELATED = 10;

function isEntry(value: unknown): value is FreeDictionaryEntry {
  return typeof value === 'object' && value !== null && typeof (value as FreeDictionaryEntry).word === 'string';
}

function absoluteAudioUrl(url: string | undefined): string | null {
  if (!url) return null;
  const absolute = url.startsWith('//') ? `https:${url}` : url;
  return /^https:\/\//.test(absolute) ? absolute : null;
}

function relatedWords(values: string[], word: string): string[] {
  return uniqueCaseInsensitive(values)
    .filter((value) => isPlainWord(value, { maxWords: 2 }) && value.toLowerCase() !== word.toLowerCase())
    .slice(0, MAX_RELATED);
}

/** Normalizes a Free Dictionary API response; returns null for a 404 body or no usable definitions. */
export function normalizeFreeDictionary(raw: unknown, word: string): ProviderLexeme | null {
  if (!Array.isArray(raw)) return null;
  const entries = raw.filter(isEntry).filter((entry) => entry.word.toLowerCase() === word.toLowerCase());
  if (entries.length === 0) return null;

  const definitions: Definition[] = [];
  const examples: string[] = [];
  const synonyms: string[] = [];
  const antonyms: string[] = [];

  for (const entry of entries) {
    for (const meaning of entry.meanings ?? []) {
      synonyms.push(...(meaning.synonyms ?? []));
      antonyms.push(...(meaning.antonyms ?? []));
      for (const def of meaning.definitions ?? []) {
        const text = def.definition ? cleanText(def.definition) : '';
        if (text.length >= 3 && definitions.length < MAX_DEFINITIONS) {
          definitions.push({ text, partOfSpeech: meaning.partOfSpeech ?? null, source: 'FREE_DICTIONARY' });
        }
        if (def.example) examples.push(cleanText(def.example));
        synonyms.push(...(def.synonyms ?? []));
        antonyms.push(...(def.antonyms ?? []));
      }
    }
  }
  if (definitions.length === 0) return null;

  const phonetics = entries.flatMap((entry) => entry.phonetics ?? []);
  const phonetic =
    entries.map((entry) => entry.phonetic).find((value): value is string => !!value?.trim()) ??
    phonetics.map((p) => p.text).find((value): value is string => !!value?.trim()) ??
    null;
  // Prefer US recordings when several are available.
  const audioUrls = phonetics.map((p) => absoluteAudioUrl(p.audio)).filter((url): url is string => url !== null);
  const audioUrl = audioUrls.find((url) => /-us\.mp3$/.test(url)) ?? audioUrls[0] ?? null;

  return {
    source: 'FREE_DICTIONARY',
    word: cleanText(word),
    partOfSpeech: definitions[0]?.partOfSpeech ?? null,
    phonetic: phonetic ? cleanText(phonetic) : null,
    definitions,
    examples: uniqueCaseInsensitive(examples).slice(0, MAX_EXAMPLES),
    synonyms: relatedWords(synonyms, word),
    antonyms: relatedWords(antonyms, word),
    stems: [word.toLowerCase()],
    audioUrl,
  };
}

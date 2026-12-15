import type { QuizType } from '../../generated/prisma/enums.js';
import type { Definition, GeneratedQuestion } from '../../domain/types.js';
import { seededRng, shuffle, type Rng } from '../../lib/random.js';
import { isPlainWord, uniqueCaseInsensitive } from '../../lib/text.js';
import { blankSentence } from './blanking.js';
import { inflectLike } from './inflections.js';
import { generateMisspellings } from './misspellings.js';

export interface QuizWord {
  word: string;
  partOfSpeech: string | null;
  definitions: Definition[];
  examples: string[];
  synonyms: string[];
  antonyms: string[];
  stems: string[];
}

export interface QuizPools {
  /** Preferred wrong words: same part of speech (e.g. Wordnik random words, matching past/seed words). */
  words: string[];
  /** Used only when `words` can't supply enough distractors. */
  fallbackWords?: string[];
  /** Definitions of other words, used as wrong answers for "what does X mean?". */
  definitions: string[];
}

const OPTIONS = 4;
const MAX_QUESTIONS = 5;
const MIN_QUESTIONS = 4;

function quote(text: string): string {
  // Drop trailing punctuation, but keep the period of a final "etc."
  return `“${text.replace(/(?<!\betc)[.;:]+$/, '')}”`;
}

/**
 * Wrong words: never the word itself, its forms or its synonyms. The preferred pool is used first
 * (closest length first); the fallback pool only fills remaining slots.
 */
function wordDistractors(
  target: string,
  quizWord: QuizWord,
  preferred: string[],
  fallback: string[],
  rng: Rng,
  exclude: string[] = [],
): string[] {
  const banned = new Set(
    [quizWord.word, ...quizWord.stems, ...quizWord.synonyms, ...exclude].map((value) => value.toLowerCase()),
  );
  const ranked = (pool: string[]) =>
    // Shuffle first so ties in length don't always pick the same words, then prefer similar lengths.
    shuffle(
      uniqueCaseInsensitive(pool).filter((candidate) => isPlainWord(candidate) && !banned.has(candidate.toLowerCase())),
      rng,
    ).sort((a, b) => Math.abs(a.length - target.length) - Math.abs(b.length - target.length));

  return uniqueCaseInsensitive([...ranked(preferred), ...ranked(fallback)]).slice(0, OPTIONS - 1);
}

function definitionDistractors(correct: string, quizWord: QuizWord, pool: string[], rng: Rng): string[] {
  const forms = [quizWord.word, ...quizWord.stems].map((form) => form.toLowerCase());
  const own = new Set(quizWord.definitions.map((def) => def.text.toLowerCase()));
  const candidates = uniqueCaseInsensitive(pool).filter((text) => {
    const lower = text.toLowerCase();
    return (
      !own.has(lower) &&
      lower !== correct.toLowerCase() &&
      text.length >= 8 &&
      text.length <= 140 &&
      !forms.some((form) => lower.includes(form))
    );
  });
  return shuffle(candidates, rng).slice(0, OPTIONS - 1);
}

function build(
  type: QuizType,
  prompt: string,
  correct: string,
  distractors: string[],
  explanation: string,
  rng: Rng,
): GeneratedQuestion | null {
  const options = uniqueCaseInsensitive([correct, ...distractors]);
  if (options.length < OPTIONS) return null;
  const shuffled = shuffle(options.slice(0, OPTIONS), rng);
  const correctIndex = shuffled.findIndex((option) => option.toLowerCase() === correct.toLowerCase());
  return correctIndex === -1 ? null : { type, prompt, options: shuffled, correctIndex, explanation };
}

/**
 * Builds 4–5 multiple-choice questions, each with exactly 4 distinct options and one correct answer.
 * Deterministic for a given `seed`, so regenerating a day's quiz gives the same result.
 */
export function generateQuiz(quizWord: QuizWord, pools: QuizPools, seed: string): GeneratedQuestion[] {
  const rng = seededRng(seed);
  const { word } = quizWord;
  const fallbackWords = pools.fallbackWords ?? [];
  const [firstDef, secondDef] = quizWord.definitions;
  if (!firstDef) return [];

  const questions: GeneratedQuestion[] = [];
  const push = (question: GeneratedQuestion | null) => {
    if (question && questions.length < MAX_QUESTIONS) questions.push(question);
  };
  const meaning = `${word} means ${quote(firstDef.text)}.`;

  // 1. Definition → word
  push(
    build(
      'DEFINITION_TO_WORD',
      `Which word means ${quote(firstDef.text)}?`,
      word,
      wordDistractors(word, quizWord, pools.words, fallbackWords, rng),
      `${capitalize(meaning)}`,
      rng,
    ),
  );

  // 2. Word → definition
  push(
    build(
      'WORD_TO_DEFINITION',
      `What does “${word}” mean?`,
      firstDef.text,
      definitionDistractors(firstDef.text, quizWord, pools.definitions, rng),
      capitalize(meaning),
      rng,
    ),
  );

  // 3. Synonym match (only when we know a synonym)
  const synonym = quizWord.synonyms.find((candidate) => isPlainWord(candidate));
  if (synonym) {
    push(
      build(
        'SYNONYM',
        `Which word is closest in meaning to “${word}”?`,
        synonym,
        wordDistractors(synonym, quizWord, [...quizWord.antonyms, ...pools.words], fallbackWords, rng, quizWord.synonyms),
        `“${synonym}” is a synonym of ${word}.`,
        rng,
      ),
    );
  }

  // 4. Fill in the blank from an example sentence (inflected forms included)
  for (const example of quizWord.examples) {
    const blanked = blankSentence(example, word, quizWord.stems);
    if (!blanked) continue;
    const distractors = wordDistractors(word, quizWord, pools.words, fallbackWords, rng).map((other) =>
      inflectLike(word, blanked.answer, other),
    );
    push(
      build(
        'FILL_IN_BLANK',
        blanked.prompt,
        blanked.answer,
        distractors,
        `The sentence uses “${blanked.answer}”: ${example}`,
        rng,
      ),
    );
    break;
  }

  // 5. Listen and choose the spelling (the app plays our audio, or TTS when there is none)
  push(
    build(
      'LISTEN_AND_CHOOSE',
      'Listen, then choose the correct spelling.',
      word,
      generateMisspellings(word, OPTIONS - 1, rng),
      `It's spelled “${word}”.`,
      rng,
    ),
  );

  // Top up to the minimum with a second definition question when synonyms/examples were missing.
  if (questions.length < MIN_QUESTIONS && secondDef) {
    push(
      build(
        'DEFINITION_TO_WORD',
        `Which word means ${quote(secondDef.text)}?`,
        word,
        wordDistractors(word, quizWord, pools.words, fallbackWords, rng),
        `${capitalize(word)} can also mean ${quote(secondDef.text)}.`,
        rng,
      ),
    );
  }

  return questions;
}

function capitalize(text: string): string {
  return text.charAt(0).toUpperCase() + text.slice(1);
}

import type { QuizQuestion, Word } from '../generated/prisma/client.js';
import type { Definition, QuizQuestionDto, WordDto } from '../domain/types.js';
import { toIsoDate } from '../lib/dates.js';
import type { AudioStorage } from '../storage/storage.js';

export function parseDefinitions(value: unknown): Definition[] {
  if (!Array.isArray(value)) return [];
  return value.filter(
    (item): item is Definition =>
      typeof item === 'object' && item !== null && typeof (item as Definition).text === 'string',
  );
}

export function toWordDto(word: Word, storage: AudioStorage): WordDto {
  return {
    id: word.id,
    word: word.word,
    date: toIsoDate(word.date),
    partOfSpeech: word.partOfSpeech,
    phonetic: word.phonetic,
    definitions: parseDefinitions(word.definitions),
    examples: word.examples,
    synonyms: word.synonyms,
    antonyms: word.antonyms,
    audioUrl: word.audioKey ? storage.publicUrl(word.audioKey) : null,
    sources: word.sources,
    // Wordnik's terms require a link to the word's Wordnik page wherever its data is shown.
    links: {
      wordnik: word.sources.includes('WORDNIK')
        ? `https://www.wordnik.com/words/${encodeURIComponent(word.word)}`
        : null,
    },
    createdAt: word.createdAt.toISOString(),
  };
}

export function toQuestionDto(question: QuizQuestion, word: Word, storage: AudioStorage): QuizQuestionDto {
  const listen = question.type === 'LISTEN_AND_CHOOSE';
  return {
    id: question.id,
    wordId: word.id,
    type: question.type,
    prompt: question.prompt,
    options: question.options,
    correctIndex: question.correctIndex,
    explanation: question.explanation,
    audioUrl: listen && word.audioKey ? storage.publicUrl(word.audioKey) : null,
    speakText: listen ? word.word : null,
  };
}

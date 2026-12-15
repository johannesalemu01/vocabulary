import type { Provider, QuizType } from '../generated/prisma/enums.js';

export type { Provider, QuizType };

export interface Definition {
  text: string;
  partOfSpeech: string | null;
  source: Provider;
}

/** What one provider knows about a word, already normalized to our shape. */
export interface ProviderLexeme {
  source: Provider;
  word: string;
  partOfSpeech: string | null;
  phonetic: string | null;
  definitions: Definition[];
  examples: string[];
  synonyms: string[];
  antonyms: string[];
  /** Inflected/variant forms that should match the word in sentences. */
  stems: string[];
  /** The provider's own audio URL; we download it and re-host it. */
  audioUrl: string | null;
}

/** The merged result of all providers for one word. */
export interface EnrichedWord {
  word: string;
  partOfSpeech: string | null;
  phonetic: string | null;
  definitions: Definition[];
  examples: string[];
  synonyms: string[];
  antonyms: string[];
  stems: string[];
  audioSourceUrl: string | null;
  audioSource: Provider | null;
  sources: Provider[];
}

export interface GeneratedQuestion {
  type: QuizType;
  prompt: string;
  options: string[];
  correctIndex: number;
  explanation: string;
}

/** Public API shape of a word. Provider-specific JSON never leaves the backend. */
export interface WordDto {
  id: string;
  word: string;
  date: string;
  partOfSpeech: string | null;
  phonetic: string | null;
  definitions: Definition[];
  examples: string[];
  synonyms: string[];
  antonyms: string[];
  audioUrl: string | null;
  sources: Provider[];
  links: { wordnik: string | null };
  createdAt: string;
}

export interface QuizQuestionDto {
  id: string;
  wordId: string;
  type: QuizType;
  prompt: string;
  options: string[];
  correctIndex: number;
  explanation: string;
  /** For LISTEN_AND_CHOOSE: the recording to play, or null to fall back to on-device TTS of `speakText`. */
  audioUrl: string | null;
  speakText: string | null;
}

/** Subset of https://api.dictionaryapi.dev/api/v2/entries/en/{word} (data from Wiktionary, CC BY-SA 3.0). */
export interface FreeDictionaryEntry {
  word: string;
  phonetic?: string;
  phonetics?: Array<{ text?: string; audio?: string }>;
  meanings?: Array<{
    partOfSpeech?: string;
    definitions?: Array<{
      definition?: string;
      example?: string;
      synonyms?: string[];
      antonyms?: string[];
    }>;
    synonyms?: string[];
    antonyms?: string[];
  }>;
  sourceUrls?: string[];
}

/** Returned with HTTP 404 when the word isn't found. */
export interface FreeDictionaryNotFound {
  title: string;
  message?: string;
  resolution?: string;
}

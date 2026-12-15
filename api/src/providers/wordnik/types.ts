/** Subset of Wordnik's wordOfTheDay response that we read. */
export interface WordnikWordOfTheDay {
  id?: number | string;
  word?: string;
  publishDate?: string;
}

/** Item of Wordnik's randomWords response. */
export interface WordnikRandomWord {
  id?: number;
  word?: string;
}

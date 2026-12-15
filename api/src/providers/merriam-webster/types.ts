/** Subset of the Merriam-Webster v3 JSON entry format that we read. */
export interface MwPronunciation {
  /** Collegiate uses MW's own respelling notation. */
  mw?: string;
  /** Learner's uses IPA. */
  ipa?: string;
  sound?: { audio?: string; ref?: string; stat?: string };
}

export interface MwEntry {
  meta: {
    id: string;
    uuid?: string;
    src?: string;
    section?: string;
    stems?: string[];
    offensive?: boolean;
  };
  hwi?: { hw?: string; prs?: MwPronunciation[] };
  fl?: string;
  shortdef?: string[];
  def?: unknown[];
}

export type MwDictionary = 'learners' | 'collegiate';

/** The API returns entries, or an array of spelling suggestions (strings) when the word isn't found. */
export type MwResponse = MwEntry[] | string[];

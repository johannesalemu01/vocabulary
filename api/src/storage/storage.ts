/** Where pronunciation audio lives. Swap implementations via STORAGE_DRIVER without code changes. */
export interface AudioStorage {
  put(key: string, body: Buffer, contentType: string): Promise<void>;
  publicUrl(key: string): string;
}

const SAFE_KEY = /^[a-z0-9][a-z0-9/_.-]*$/;

export function assertSafeKey(key: string): void {
  if (!SAFE_KEY.test(key) || key.includes('..')) {
    throw new Error(`Unsafe storage key: ${key}`);
  }
}

export function audioKeyFor(isoDate: string, word: string): string {
  const slug = word
    .toLowerCase()
    .normalize('NFKD')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return `audio/${isoDate}-${slug || 'word'}.mp3`;
}

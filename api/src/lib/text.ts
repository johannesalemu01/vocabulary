/** Collapses whitespace and tidies spacing before punctuation. */
export function cleanText(value: string): string {
  return value
    .replace(/\s+/g, ' ')
    .replace(/\s+([,.;:!?)])/g, '$1')
    .replace(/([(“])\s+/g, '$1')
    .trim();
}

/** Removes HTML/XML tags (Wordnik and some sources embed `<xref>`, `<em>` etc.). */
export function stripTags(value: string): string {
  return value.replace(/<[^>]*>/g, '');
}

export function uniqueCaseInsensitive(values: Iterable<string>): string[] {
  const seen = new Set<string>();
  const result: string[] = [];
  for (const value of values) {
    const key = value.trim().toLowerCase();
    if (!key || seen.has(key)) continue;
    seen.add(key);
    result.push(value.trim());
  }
  return result;
}

export function escapeRegExp(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** True for a plain dictionary word or short phrase (letters, spaces, hyphens, apostrophes). */
export function isPlainWord(value: string, { maxWords = 1 }: { maxWords?: number } = {}): boolean {
  const trimmed = value.trim();
  if (!/^[A-Za-z][A-Za-z' -]*[A-Za-z]$/.test(trimmed)) return false;
  return trimmed.split(/\s+/).length <= maxWords;
}

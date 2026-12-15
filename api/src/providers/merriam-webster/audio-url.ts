export type MwAudioFormat = 'mp3' | 'wav' | 'ogg';

/**
 * Builds a pronunciation URL from `prs[].sound.audio`, following the subdirectory rules in
 * https://dictionaryapi.com/products/json (section "Pronunciations: prs"):
 *   - starts with "bix" → "bix"
 *   - starts with "gg" → "gg"
 *   - starts with a number or punctuation (e.g. "_") → "number"
 *   - otherwise → the first letter of the filename
 */
export function mwAudioUrl(audio: string, format: MwAudioFormat = 'mp3'): string | null {
  if (!/^[A-Za-z0-9_]+$/.test(audio)) return null;

  let subdirectory: string;
  if (audio.startsWith('bix')) subdirectory = 'bix';
  else if (audio.startsWith('gg')) subdirectory = 'gg';
  else if (/^[^A-Za-z]/.test(audio)) subdirectory = 'number';
  else subdirectory = audio.charAt(0).toLowerCase();

  return `https://media.merriam-webster.com/audio/prons/en/us/${format}/${subdirectory}/${audio}.${format}`;
}

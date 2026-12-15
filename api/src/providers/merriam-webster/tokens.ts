import { cleanText } from '../../lib/text.js';

/** Cross-reference tokens whose first field is the visible text, e.g. {sx|bright||} or {d_link|moon|moon:1}. */
const LINK_TOKEN = /\{(?:a_link|d_link|i_link|et_link|mat|sx|dxt)\|([^|}]*)[^}]*\}/g;
/** Blocks that hold editorial cross-reference notes we don't show. */
const NOTE_BLOCKS = /\{(dx|dx_def|dx_ety|ma)\}.*?\{\/\1\}/g;
/** Any remaining formatting token such as {it}, {/it}, {wi}, {bc}, {b}, {sc}, {p_br}. */
const FORMAT_TOKEN = /\{\/?[a-z_]+\}/g;

/** Converts MW's inline markup to plain text. */
export function stripMwTokens(value: string): string {
  return cleanText(
    value
      .replace(/\{ldquo\}/g, '“')
      .replace(/\{rdquo\}/g, '”')
      .replace(/\{bc\}/g, ' ')
      .replace(/\{p_br\}/g, ' ')
      .replace(NOTE_BLOCKS, ' ')
      .replace(LINK_TOKEN, '$1')
      .replace(FORMAT_TOKEN, ''),
  );
}

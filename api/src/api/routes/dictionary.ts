import { Router } from 'express';
import { z } from 'zod';
import { AppError } from '../../lib/errors.js';
import { normalizeTerm, type Dictionary } from '../../services/dictionary.js';
import { parseInput } from '../middleware/validate.js';

const termParam = z.object({
  term: z.string().transform((value, ctx) => {
    const term = normalizeTerm(value);
    if (!term) {
      ctx.addIssue({ code: 'custom', message: 'Enter a single word or short phrase (letters, spaces, - and \' only)' });
      return z.NEVER;
    }
    return term;
  }),
});

/** Looks up any English word: `GET /dictionary/:term`. */
export function dictionaryRouter(deps: { dictionary: Dictionary }): Router {
  const router = Router();

  router.get('/:term', async (req, res) => {
    const { term } = parseInput(termParam, req.params);
    const result = await deps.dictionary.lookup(term);
    switch (result.status) {
      case 'found':
        res.json({ data: result.entry });
        return;
      case 'not_found':
        throw AppError.notFound(`No definition found for “${term}”`, { suggestions: result.suggestions });
      case 'unavailable':
        throw AppError.unavailable('The dictionary is unavailable right now. Please try again in a little while.');
    }
  });

  return router;
}

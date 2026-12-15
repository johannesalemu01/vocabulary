import type { QuizQuestion, Word } from '../../generated/prisma/client.js';
import type { QuizQuestionDto } from '../../domain/types.js';
import { addDays, toIsoDate } from '../../lib/dates.js';
import type { Db } from '../../lib/prisma.js';
import { seededRng, shuffle } from '../../lib/random.js';
import type { AudioStorage } from '../../storage/storage.js';
import { toQuestionDto } from '../word-dto.js';

export interface ReviewQuizDto {
  days: number;
  words: Array<{ id: string; word: string; date: string }>;
  questions: Array<QuizQuestionDto & { word: string }>;
}

/**
 * Mixes stored questions from the last `days` days, taking one question per word in turn
 * so every word appears before any word repeats. Stable for a given day.
 */
export async function buildReviewQuiz(
  db: Db,
  storage: AudioStorage,
  options: { today: Date; days: number; limit: number },
): Promise<ReviewQuizDto> {
  const since = addDays(options.today, -(options.days - 1));
  const words = await db.word.findMany({
    where: { date: { gte: since, lte: options.today } },
    include: { questions: { orderBy: { position: 'asc' } } },
    orderBy: { date: 'desc' },
  });

  const rng = seededRng(`review:${toIsoDate(options.today)}:${options.days}`);
  const perWord = words.map((word) => ({ word, questions: shuffle(word.questions, rng) }));

  const picked: Array<{ question: QuizQuestion; word: Word }> = [];
  for (let round = 0; picked.length < options.limit; round++) {
    let added = false;
    for (const { word, questions } of perWord) {
      const question = questions[round];
      if (!question) continue;
      picked.push({ question, word });
      added = true;
      if (picked.length >= options.limit) break;
    }
    if (!added) break;
  }

  return {
    days: options.days,
    words: words.map((word) => ({ id: word.id, word: word.word, date: toIsoDate(word.date) })),
    questions: shuffle(picked, rng).map(({ question, word }) => ({
      ...toQuestionDto(question, word, storage),
      word: word.word,
    })),
  };
}

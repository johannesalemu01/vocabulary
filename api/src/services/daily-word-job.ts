import type { SeedWord, Word } from '../generated/prisma/client.js';
import type { JobTrigger, Provider } from '../generated/prisma/enums.js';
import type { EnrichedWord } from '../domain/types.js';
import { addDays, toIsoDate, utcDay } from '../lib/dates.js';
import type { ExternalHttpClient } from '../lib/http-client.js';
import type { Logger } from '../lib/logger.js';
import type { Db } from '../lib/prisma.js';
import { seededRng } from '../lib/random.js';
import { uniqueCaseInsensitive } from '../lib/text.js';
import type { FreeDictionaryClient } from '../providers/free-dictionary/client.js';
import type { MerriamWebsterClient } from '../providers/merriam-webster/client.js';
import type { WordnikClient } from '../providers/wordnik/client.js';
import { audioKeyFor, type AudioStorage } from '../storage/storage.js';
import { enrichWord } from './enrichment.js';
import { withJobLock } from './job-lock.js';
import { generateQuiz, type QuizPools } from './quiz/generator.js';
import { generateInflections } from './quiz/inflections.js';
import { parseDefinitions } from './word-dto.js';

const LOCK_NAME = 'daily-word';
const LOCK_TTL_MS = 10 * 60_000;
const NO_REPEAT_DAYS = 365;
const MIN_AUDIO_BYTES = 1_000;
const MAX_AUDIO_BYTES = 2_000_000;
/** After a failed on-demand run, app requests serve the latest word for this long before retrying. */
const ON_DEMAND_RETRY_MS = 10 * 60_000;

export interface DailyJobDeps {
  db: Db;
  http: ExternalHttpClient;
  wordnik: WordnikClient | null;
  merriamWebster: MerriamWebsterClient;
  freeDictionary: FreeDictionaryClient;
  storage: AudioStorage;
  logger: Logger;
  now?: () => Date;
}

export type JobOutcome =
  | {
      status: 'created' | 'replaced';
      date: string;
      word: string;
      wordId: string;
      questions: number;
      externalCalls: number;
      sources: Provider[];
    }
  | { status: 'exists'; date: string; word: string; wordId: string }
  | { status: 'locked'; date: string };

interface ChosenWord {
  enriched: EnrichedWord;
  seedId: string | null;
}

export class DailyWordJob {
  private onDemand: Promise<void> | null = null;
  private onDemandFailedAt: number | null = null;

  constructor(private readonly deps: DailyJobDeps) {}

  /**
   * Creates today's word now if the scheduled run hasn't (e.g. the server was off or asleep at
   * 00:05 UTC). Waits at most `waitMs`; a slower run carries on in the background. After a
   * failure it doesn't retry for a while, so a provider outage can't turn every app open into
   * a new run.
   */
  async ensureToday(waitMs = 8_000): Promise<void> {
    const clock = this.deps.now ?? (() => new Date());
    if (this.onDemandFailedAt !== null && clock().getTime() - this.onDemandFailedAt < ON_DEMAND_RETRY_MS) return;

    this.onDemand ??= this.run({ trigger: 'REQUEST' })
      .then(
        () => {
          this.onDemandFailedAt = null;
        },
        (error: unknown) => {
          this.onDemandFailedAt = clock().getTime();
          this.deps.logger.error({ err: error instanceof Error ? error.message : String(error) }, 'on-demand daily job failed');
        },
      )
      .finally(() => {
        this.onDemand = null;
      });

    let timer: NodeJS.Timeout | undefined;
    const timeout = new Promise<void>((resolve) => {
      timer = setTimeout(resolve, waitMs);
    });
    try {
      await Promise.race([this.onDemand, timeout]);
    } finally {
      clearTimeout(timer);
    }
  }

  async run(options: { trigger: JobTrigger; date?: Date; force?: boolean }): Promise<JobOutcome> {
    const day = utcDay(options.date ?? (this.deps.now ?? (() => new Date()))());
    const locked = await withJobLock(this.deps.db, LOCK_NAME, LOCK_TTL_MS, () =>
      this.runLocked(day, options.trigger, options.force ?? false),
    );
    if (!locked.acquired) {
      this.deps.logger.warn({ date: toIsoDate(day) }, 'daily job already running; skipped');
      return { status: 'locked', date: toIsoDate(day) };
    }
    return locked.result;
  }

  private async runLocked(day: Date, trigger: JobTrigger, force: boolean): Promise<JobOutcome> {
    const { db, http, logger } = this.deps;
    const iso = toIsoDate(day);
    const existing = await db.word.findUnique({ where: { date: day } });
    if (existing && !force) return { status: 'exists', date: iso, word: existing.word, wordId: existing.id };

    const run = await db.jobRun.create({ data: { date: day, trigger, status: 'RUNNING' } });
    const callsBefore = http.attempts;
    const log = logger.child({ job: 'daily-word', date: iso, trigger, runId: run.id });
    log.info('daily job started');

    try {
      const { enriched, seedId } = await this.chooseWord(day, log, existing);
      // A forced rebuild of the same word keeps its already re-hosted audio instead of downloading it again.
      const audioKey =
        existing?.audioKey && existing.word.toLowerCase() === enriched.word.toLowerCase()
          ? existing.audioKey
          : await this.storeAudio(iso, enriched, log);
      const pools = await this.buildPools(day, enriched, log);
      const questions = generateQuiz(enriched, pools, `${iso}:${enriched.word}`);
      if (questions.length < 4) log.warn({ questions: questions.length }, 'fewer quiz questions than expected');

      const fields = {
        word: enriched.word,
        partOfSpeech: enriched.partOfSpeech,
        phonetic: enriched.phonetic,
        definitions: enriched.definitions.map((d) => ({ ...d })),
        examples: enriched.examples,
        synonyms: enriched.synonyms,
        antonyms: enriched.antonyms,
        stems: enriched.stems,
        audioKey,
        sources: enriched.sources,
      };
      const questionRows = questions.map((question, position) => ({ ...question, position }));

      const saved = await db.$transaction(async (tx) => {
        const word = existing
          ? await tx.word.update({
              where: { id: existing.id },
              data: { ...fields, questions: { deleteMany: {}, create: questionRows } },
            })
          : await tx.word.create({ data: { ...fields, date: day, questions: { create: questionRows } } });
        if (seedId) await tx.seedWord.update({ where: { id: seedId }, data: { usedOn: day } });
        return word;
      });

      const externalCalls = http.attempts - callsBefore;
      await db.jobRun.update({
        where: { id: run.id },
        data: { status: 'SUCCEEDED', word: saved.word, externalCalls, finishedAt: new Date() },
      });
      log.info({ word: saved.word, questions: questions.length, externalCalls, sources: enriched.sources }, 'daily job finished');

      return {
        status: existing ? 'replaced' : 'created',
        date: iso,
        word: saved.word,
        wordId: saved.id,
        questions: questions.length,
        externalCalls,
        sources: enriched.sources,
      };
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      await db.jobRun.update({
        where: { id: run.id },
        data: { status: 'FAILED', error: message.slice(0, 2000), externalCalls: http.attempts - callsBefore, finishedAt: new Date() },
      });
      log.error({ err: message }, 'daily job failed');
      throw error;
    }
  }

  /**
   * Wordnik's word of the day first; the curated seed list when it's missing, repeated or unusable.
   * When rebuilding a day that used a seed word, the same seed is reused so the rebuild is served from cache.
   */
  private async chooseWord(day: Date, log: Logger, existing: Word | null): Promise<ChosenWord> {
    const { db, wordnik } = this.deps;

    if (existing?.sources.includes('SEED')) {
      const seed = await db.seedWord.findUnique({ where: { word: existing.word } });
      if (seed) {
        log.info({ word: seed.word }, 'rebuilding with the same seed word');
        return { enriched: mergeSeed(seed, await enrichWord(seed.word, this.deps)), seedId: seed.id };
      }
    }

    const recent = await db.word.findMany({
      where: { date: { gte: addDays(day, -NO_REPEAT_DAYS), not: day } },
      select: { word: true },
    });
    const used = new Set(recent.map((row) => row.word.toLowerCase()));

    if (wordnik) {
      try {
        const candidate = await wordnik.wordOfTheDay(day);
        if (!candidate) log.warn('Wordnik returned no usable word of the day');
        else if (used.has(candidate.toLowerCase())) log.info({ word: candidate }, 'word of the day used recently; skipping');
        else {
          const enriched = await enrichWord(candidate, this.deps);
          if (enriched) return { enriched: { ...enriched, sources: ['WORDNIK', ...enriched.sources] }, seedId: null };
          log.warn({ word: candidate }, 'no provider had a usable definition; falling back to seed list');
        }
      } catch (error) {
        log.error({ err: error instanceof Error ? error.message : String(error) }, 'Wordnik word of the day failed');
      }
    } else {
      log.info('Wordnik disabled (no API key); using seed list');
    }

    const seed = await this.pickSeed(day, used);
    const enriched = await enrichWord(seed.word, this.deps);
    return { enriched: mergeSeed(seed, enriched), seedId: seed.id };
  }

  private async pickSeed(day: Date, used: Set<string>): Promise<SeedWord> {
    const seeds = await this.deps.db.seedWord.findMany({
      orderBy: [{ usedOn: { sort: 'asc', nulls: 'first' } }, { word: 'asc' }],
      take: 30,
    });
    const candidates = seeds.filter((seed) => !used.has(seed.word.toLowerCase()));
    const pool = candidates.length > 0 ? candidates : seeds;
    if (pool.length === 0) throw new Error('No seed words available. Run `npm run db:seed`.');
    // Pick among the least-recently-used few so the order isn't predictable.
    const index = Math.floor(seededRng(`seed:${toIsoDate(day)}`)() * Math.min(5, pool.length));
    return pool[index] ?? (pool[0] as SeedWord);
  }

  /** Re-hosts the pronunciation in our storage, since provider audio URLs can change or expire. */
  private async storeAudio(iso: string, enriched: EnrichedWord, log: Logger): Promise<string | null> {
    if (!enriched.audioSourceUrl || !enriched.audioSource) return null;
    try {
      const response = await this.deps.http.getBinary(enriched.audioSource, enriched.audioSourceUrl);
      const body = response.body;
      if (response.status !== 200 || !body) return null;
      if (body.length < MIN_AUDIO_BYTES || body.length > MAX_AUDIO_BYTES) {
        log.warn({ bytes: body.length }, 'audio size out of range; skipping');
        return null;
      }
      if (response.contentType && !/audio|mpeg|octet-stream/i.test(response.contentType)) {
        log.warn({ contentType: response.contentType }, 'unexpected audio content type; skipping');
        return null;
      }
      const key = audioKeyFor(iso, enriched.word);
      await this.deps.storage.put(key, body, 'audio/mpeg');
      return key;
    } catch (error) {
      log.error({ err: error instanceof Error ? error.message : String(error) }, 'audio download failed; app will use TTS');
      return null;
    }
  }

  private async buildPools(day: Date, enriched: EnrichedWord, log: Logger): Promise<QuizPools> {
    const { db, wordnik } = this.deps;
    const length = enriched.word.length;
    const primaryPos = enriched.partOfSpeech?.toLowerCase().split(/\s+/).pop() ?? null;
    const samePos = (pos: string | null) => !primaryPos || !pos || pos.toLowerCase().includes(primaryPos);

    let randomWords: string[] = [];
    if (wordnik) {
      try {
        randomWords = await wordnik.randomWords({
          partOfSpeech: enriched.partOfSpeech,
          minLength: Math.max(3, length - 2),
          maxLength: length + 2,
          limit: 15,
        });
      } catch (error) {
        log.warn({ err: error instanceof Error ? error.message : String(error) }, 'random words failed; using local pools');
      }
    }

    const [pastWords, seeds] = await Promise.all([
      db.word.findMany({
        where: { date: { not: day } },
        orderBy: { date: 'desc' },
        take: 60,
        select: { word: true, partOfSpeech: true, definitions: true },
      }),
      db.seedWord.findMany({ select: { word: true, partOfSpeech: true, definition: true } }),
    ]);

    const local = [...pastWords, ...seeds];
    const words = uniqueCaseInsensitive([
      ...randomWords,
      ...local.filter((row) => samePos(row.partOfSpeech)).map((row) => row.word),
    ]);
    const fallbackWords = uniqueCaseInsensitive(local.map((row) => row.word));

    const definitions = uniqueCaseInsensitive([
      ...pastWords.flatMap((row) => parseDefinitions(row.definitions).slice(0, 1).map((d) => d.text)),
      ...seeds.map((seed) => seed.definition),
    ]);

    return { words, fallbackWords, definitions };
  }
}

/** Combines a seed word's curated data with whatever providers returned for it. */
export function mergeSeed(seed: SeedWord, enriched: EnrichedWord | null): EnrichedWord {
  if (!enriched) {
    return {
      word: seed.word,
      partOfSpeech: seed.partOfSpeech,
      phonetic: seed.phonetic,
      definitions: [{ text: seed.definition, partOfSpeech: seed.partOfSpeech, source: 'SEED' }],
      examples: [seed.example],
      synonyms: seed.synonyms,
      antonyms: seed.antonyms,
      stems: generateInflections(seed.word),
      audioSourceUrl: null,
      audioSource: null,
      sources: ['SEED'],
    };
  }
  return {
    ...enriched,
    phonetic: enriched.phonetic ?? seed.phonetic,
    examples: uniqueCaseInsensitive([...enriched.examples, seed.example]).slice(0, 3),
    synonyms: uniqueCaseInsensitive([...enriched.synonyms, ...seed.synonyms]).slice(0, 8),
    antonyms: uniqueCaseInsensitive([...enriched.antonyms, ...seed.antonyms]).slice(0, 6),
    sources: [...new Set<Provider>([...enriched.sources, 'SEED'])],
  };
}

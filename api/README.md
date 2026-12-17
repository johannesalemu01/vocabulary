# WordDaily API

Backend for WordDaily: picks a word every day, enriches it from dictionary providers, re-hosts its pronunciation, generates a quiz and serves everything over a small REST API. The mobile app only ever talks to this API; provider API keys stay here.

## How the daily job works

Runs at **00:05 UTC** (`DAILY_JOB_CRON`), on boot if today's word is missing, and on demand via `POST /api/v1/admin/refresh-today`.

1. **Pick the word.** Uses Wordnik's word of the day. If Wordnik is disabled, fails, repeats a word from the last year, or no provider can define the word, it falls back to the curated `SeedWord` list.
2. **Enrich it.** Merriam-Webster Learner's, then Collegiate (definitions, part of speech, pronunciation, examples, inflected forms), plus the Free Dictionary API (synonyms, antonyms, extra examples; fallback definitions and audio).
3. **Re-host the audio.** Downloads the mp3 into our storage (local disk or S3/R2) and stores the key.
4. **Generate the quiz.** Creates 4–5 questions with 4 options each: definition→word, word→definition, synonym, fill-in-the-blank (inflected forms are blanked too) and listen-and-choose (misspellings).
5. **Save it.** Everything is stored in one normalized `Word` row plus its `QuizQuestion` rows, in a single transaction.

Every external call goes through `ExternalHttpClient`. Each call gets a timeout, retries with exponential backoff (429/5xx/network errors), a structured log line, and a check against the daily budget stored in `ApiUsage`. A typical day uses 5–7 calls, and the default cap is 20. Raw Merriam-Webster and Free Dictionary responses are cached in `ProviderCache`, misses included, so a word is never looked up twice.

### Provider terms (why Wordnik is used only to pick words)

- **Wordnik's** API terms forbid storing or caching its content, except short-lived display caching. So we keep only the headword from the word of the day and the random words used as quiz distractors. Its definitions and examples are never stored. Attribution: show the "Powered by Wordnik" logo linking to wordnik.com, and link each word to `https://www.wordnik.com/words/<word>` (provided in `links.wordnik`).
- **Merriam-Webster's** free tier is non-commercial: at most 1,000 queries/day per dictionary and at most two dictionaries. Its terms also restrict automated queries without written approval, so ask MW before running this in production.
- **Free Dictionary API** data comes from Wiktionary (CC BY-SA 3.0), so credit Wiktionary in the app.

This is a summary of the terms, not legal advice. Check the current terms before launching.

## Setup (local development, no Docker needed)

Requirements: Node 22.12+ (developed on Node 24) and a PostgreSQL database. A free [Neon](https://neon.tech) project works well.

```bash
cd api
npm install
cp .env.example .env        # then fill it in (see below)
npm run db:migrate          # creates the tables (uses DIRECT_URL)
npm run db:seed             # loads the fallback word list
npm run job:run             # fetches today's word once, to check everything works
npm run dev                 # starts the API on http://localhost:3000 with reload
```

### `.env` essentials

| Variable | What to put there |
|---|---|
| `DATABASE_URL` | Neon **pooled** connection string (host contains `-pooler`), ending in `?sslmode=verify-full` (Neon shows `require`; either works) |
| `DIRECT_URL` | Neon **direct** connection string (pooling off), used for migrations |
| `MW_LEARNERS_API_KEY` / `MW_COLLEGIATE_API_KEY` | From dictionaryapi.com. MW issues a separate key per dictionary. |
| `WORDNIK_API_KEY` | From developer.wordnik.com (optional; without it the seed list is used) |
| `ADMIN_TOKEN` | Random 32+ byte string: `openssl rand -hex 32` |
| `PUBLIC_BASE_URL` | URL clients use to reach the API; audio URLs are built from it in local-storage mode |

The API runs without any provider keys. Words then come from the seed list, and the app falls back to on-device text-to-speech.

### Switching audio storage to Cloudflare R2 or S3

Set `STORAGE_DRIVER=s3` and fill in `S3_BUCKET`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY` and `S3_PUBLIC_BASE_URL`. For R2, also set `S3_ENDPOINT=https://<account-id>.r2.cloudflarestorage.com` and keep `S3_REGION=auto`. No code changes are needed.

### Upgrading API plans

Raise `BUDGET_*_PER_DAY` in the environment. Limits are enforced per provider and in total, per UTC day.
Dictionary searches have their own allowance (`LOOKUP_BUDGET_*_PER_DAY`), counted separately so a busy
day of searching can't stop the next word from being created. Repeat searches come from the cache and cost nothing.

## API

Base path `/api/v1`. Successful responses are `{ "data": ... }`. Errors are always:

```json
{ "error": { "code": "VALIDATION_ERROR", "message": "Invalid request", "details": [{ "path": "limit", "message": "..." }] } }
```

| Method & path | Description |
|---|---|
| `GET /health` | Liveness + database check (503 when the DB is unreachable) |
| `GET /words/today` | Today's word (UTC). If the scheduled run was missed, creates it on the spot (waits up to 8 s); otherwise falls back to the latest word, so check `date`. |
| `GET /words/:date` | Word for `YYYY-MM-DD` |
| `GET /words?page=1&limit=20&q=eph` | Archive, newest first; `q` searches words and synonyms. Includes `pagination`. |
| `GET /words/:id/quiz` | The word plus its 4–5 stored questions |
| `GET /quiz/review?days=7&limit=10` | Mixed review quiz from the last N days (1–30) |
| `GET /dictionary/:term` | Looks up any word or short phrase (letters, spaces, `-`, `'`; up to 40). Past words of the day come from the database and include `featured: { date, wordId }`. A miss is a 404 with `error.suggestions` (similar spellings); 503 when every provider is down or today's lookup budget is used up. Limited to `LOOKUP_RATE_LIMIT_MAX` per minute per client. |
| `POST /admin/refresh-today` | Runs the daily job. `Authorization: Bearer $ADMIN_TOKEN`. Body: `{ "force": true, "date": "2026-12-15" }` (both optional) |

Example:

```bash
curl -s localhost:3000/api/v1/words/today | jq
curl -s -X POST localhost:3000/api/v1/admin/refresh-today \
  -H "Authorization: Bearer $ADMIN_TOKEN" -H 'Content-Type: application/json' -d '{"force":true}'
```

The public endpoints are rate-limited per IP (`RATE_LIMIT_MAX` per `RATE_LIMIT_WINDOW_MS`), and admin endpoints to 5/min. CORS only matters for browsers: mobile apps send no `Origin` header, and browser origins must be listed in `CORS_ORIGINS`.

### Reaching the API from a phone

- **Android emulator:** use `http://10.0.2.2:3000`.
- **Physical phone on the same Wi-Fi:** use your Mac's LAN IP (`ipconfig getifaddr en0`), e.g. `http://192.168.1.20:3000`, and set `PUBLIC_BASE_URL` to the same value so audio URLs resolve.

## Project layout

```
prisma/            schema, migrations, seed list
src/config/        Zod-validated environment
src/lib/           HTTP client (retry/backoff/budget), logger, errors, dates, Prisma
src/providers/     Wordnik, Merriam-Webster, Free Dictionary clients + normalizers
src/storage/       AudioStorage interface, local disk and S3/R2 implementations
src/services/      enrichment, daily job, job lock, quiz generator/review, DTO mapping
src/api/           Express app, routes, middleware
```

## Scripts

| Command | Purpose |
|---|---|
| `npm run dev` | API with reload |
| `npm run job:run [-- --force] [-- --date YYYY-MM-DD]` | Run the daily job once from the CLI |
| `npm run db:migrate` | Apply migrations (`prisma migrate deploy`) |
| `npm run db:migrate:new -- --name <change>` | Create a new migration after editing the schema |
| `npm run db:seed` | Load or refresh the fallback word list |
| `npm run typecheck` / `npm test` | Type check / run tests |
| `npm run build && npm start` | Production build and start |

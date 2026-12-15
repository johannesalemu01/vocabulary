-- CreateSchema
CREATE SCHEMA IF NOT EXISTS "public";

-- CreateEnum
CREATE TYPE "Provider" AS ENUM ('WORDNIK', 'MW_LEARNERS', 'MW_COLLEGIATE', 'FREE_DICTIONARY', 'SEED');

-- CreateEnum
CREATE TYPE "QuizType" AS ENUM ('DEFINITION_TO_WORD', 'WORD_TO_DEFINITION', 'SYNONYM', 'FILL_IN_BLANK', 'LISTEN_AND_CHOOSE');

-- CreateEnum
CREATE TYPE "JobTrigger" AS ENUM ('CRON', 'ADMIN', 'STARTUP', 'CLI');

-- CreateEnum
CREATE TYPE "JobStatus" AS ENUM ('RUNNING', 'SUCCEEDED', 'FAILED');

-- CreateTable
CREATE TABLE "Word" (
    "id" TEXT NOT NULL,
    "word" TEXT NOT NULL,
    "date" DATE NOT NULL,
    "partOfSpeech" TEXT,
    "phonetic" TEXT,
    "definitions" JSONB NOT NULL,
    "examples" TEXT[],
    "synonyms" TEXT[],
    "antonyms" TEXT[],
    "stems" TEXT[],
    "audioKey" TEXT,
    "sources" "Provider"[],
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Word_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "QuizQuestion" (
    "id" TEXT NOT NULL,
    "wordId" TEXT NOT NULL,
    "type" "QuizType" NOT NULL,
    "prompt" TEXT NOT NULL,
    "options" TEXT[],
    "correctIndex" INTEGER NOT NULL,
    "explanation" TEXT NOT NULL,
    "position" INTEGER NOT NULL,

    CONSTRAINT "QuizQuestion_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "SeedWord" (
    "id" TEXT NOT NULL,
    "word" TEXT NOT NULL,
    "partOfSpeech" TEXT NOT NULL,
    "phonetic" TEXT,
    "definition" TEXT NOT NULL,
    "example" TEXT NOT NULL,
    "synonyms" TEXT[],
    "antonyms" TEXT[],
    "usedOn" DATE,

    CONSTRAINT "SeedWord_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ProviderCache" (
    "id" TEXT NOT NULL,
    "provider" "Provider" NOT NULL,
    "resource" TEXT NOT NULL,
    "key" TEXT NOT NULL,
    "status" INTEGER NOT NULL,
    "payload" JSONB NOT NULL,
    "fetchedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ProviderCache_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ApiUsage" (
    "provider" "Provider" NOT NULL,
    "day" DATE NOT NULL,
    "calls" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "ApiUsage_pkey" PRIMARY KEY ("provider","day")
);

-- CreateTable
CREATE TABLE "JobRun" (
    "id" TEXT NOT NULL,
    "date" DATE NOT NULL,
    "trigger" "JobTrigger" NOT NULL,
    "status" "JobStatus" NOT NULL,
    "word" TEXT,
    "externalCalls" INTEGER NOT NULL DEFAULT 0,
    "error" TEXT,
    "startedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "finishedAt" TIMESTAMP(3),

    CONSTRAINT "JobRun_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "JobLock" (
    "name" TEXT NOT NULL,
    "holder" TEXT NOT NULL,
    "lockedUntil" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "JobLock_pkey" PRIMARY KEY ("name")
);

-- CreateIndex
CREATE UNIQUE INDEX "Word_date_key" ON "Word"("date");

-- CreateIndex
CREATE INDEX "Word_word_idx" ON "Word"("word");

-- CreateIndex
CREATE UNIQUE INDEX "QuizQuestion_wordId_position_key" ON "QuizQuestion"("wordId", "position");

-- CreateIndex
CREATE UNIQUE INDEX "SeedWord_word_key" ON "SeedWord"("word");

-- CreateIndex
CREATE UNIQUE INDEX "ProviderCache_provider_resource_key_key" ON "ProviderCache"("provider", "resource", "key");

-- CreateIndex
CREATE INDEX "JobRun_date_idx" ON "JobRun"("date");

-- AddForeignKey
ALTER TABLE "QuizQuestion" ADD CONSTRAINT "QuizQuestion_wordId_fkey" FOREIGN KEY ("wordId") REFERENCES "Word"("id") ON DELETE CASCADE ON UPDATE CASCADE;


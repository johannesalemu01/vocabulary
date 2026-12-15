import { readFile } from 'node:fs/promises';
import { z } from 'zod';
import { loadEnv } from '../src/config/env.js';
import { createPrisma } from '../src/lib/prisma.js';

const seedWordSchema = z.object({
  word: z.string().regex(/^[a-z][a-z-]*$/),
  partOfSpeech: z.string().min(1),
  phonetic: z.string().optional(),
  definition: z.string().min(5),
  example: z.string().min(10),
  synonyms: z.array(z.string()).default([]),
  antonyms: z.array(z.string()).default([]),
});

const env = loadEnv();
const db = createPrisma(env.DATABASE_URL);

try {
  const raw: unknown = JSON.parse(await readFile(new URL('./seed-words.json', import.meta.url), 'utf8'));
  const words = z.array(seedWordSchema).parse(raw);

  for (const { word, ...data } of words) {
    if (!data.example.toLowerCase().includes(word.slice(0, Math.max(4, word.length - 3)))) {
      throw new Error(`Seed example for "${word}" doesn't use the word`);
    }
    // usedOn is left alone on update so re-seeding doesn't reset the rotation.
    await db.seedWord.upsert({
      where: { word },
      create: { word, ...data, phonetic: data.phonetic ?? null },
      update: { ...data, phonetic: data.phonetic ?? null },
    });
  }
  console.log(`Seeded ${words.length} fallback words.`);
} finally {
  await db.$disconnect();
}

import { existsSync } from 'node:fs';
import { defineConfig } from 'prisma/config';

if (existsSync('.env')) process.loadEnvFile('.env');

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: {
    path: 'prisma/migrations',
    seed: 'tsx prisma/seed.ts',
  },
  datasource: {
    // Migrations need a direct (non-pooled) connection on Neon. `prisma generate` doesn't connect,
    // so an empty value is fine there (e.g. during a Docker build).
    url: process.env.DIRECT_URL ?? process.env.DATABASE_URL ?? '',
  },
});

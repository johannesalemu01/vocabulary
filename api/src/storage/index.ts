import type { Env } from '../config/env.js';
import { LocalDiskStorage } from './local-disk.js';
import { S3Storage } from './s3.js';
import type { AudioStorage } from './storage.js';

export type { AudioStorage };
export { LocalDiskStorage, S3Storage };

export function createStorage(env: Env): AudioStorage {
  if (env.STORAGE_DRIVER === 's3') {
    // env validation guarantees these are present when the driver is s3.
    return new S3Storage({
      bucket: env.S3_BUCKET!,
      region: env.S3_REGION,
      endpoint: env.S3_ENDPOINT,
      accessKeyId: env.S3_ACCESS_KEY_ID!,
      secretAccessKey: env.S3_SECRET_ACCESS_KEY!,
      publicBaseUrl: env.S3_PUBLIC_BASE_URL!,
    });
  }
  return new LocalDiskStorage(env.LOCAL_STORAGE_DIR, env.PUBLIC_BASE_URL);
}

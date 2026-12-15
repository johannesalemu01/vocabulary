import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { assertSafeKey, type AudioStorage } from './storage.js';

/** Development storage: files on disk, served by the API under /media. */
export class LocalDiskStorage implements AudioStorage {
  readonly rootDir: string;

  constructor(
    rootDir: string,
    private readonly publicBaseUrl: string,
  ) {
    this.rootDir = path.resolve(rootDir);
  }

  async put(key: string, body: Buffer): Promise<void> {
    assertSafeKey(key);
    const target = path.join(this.rootDir, key);
    await mkdir(path.dirname(target), { recursive: true });
    await writeFile(target, body);
  }

  publicUrl(key: string): string {
    return `${this.publicBaseUrl.replace(/\/+$/, '')}/media/${key}`;
  }
}

import fs from 'node:fs/promises';
import path from 'node:path';
import { logWarn } from './logger.js';

export async function safeUnlink(filePath) {
  if (!filePath) return;
  try {
    await fs.unlink(filePath);
  } catch (err) {
    if (err?.code !== 'ENOENT') {
      logWarn('temp_file_cleanup_failed', { path: path.basename(String(filePath)) });
    }
  }
}

export async function safeRmDir(dirPath) {
  if (!dirPath) return;
  try {
    await fs.rm(dirPath, { recursive: true, force: true });
  } catch {
    logWarn('temp_dir_cleanup_failed', { path: path.basename(String(dirPath)) });
  }
}

import fs from 'node:fs/promises';
import path from 'node:path';
import { BlobReader, ZipReader, Uint8ArrayWriter, configure } from '@zip.js/zip.js';
import { config } from '../config.js';

configure({ useWebWorkers: false });

/**
 * Securely open Share-Code protected Offline e-KYC ZIP and return XML bytes.
 * Guards: entry count, ZIP Slip, uncompressed size, XML-only payload.
 */
export async function extractOfflineXmlFromZip(zipPath, shareCode) {
  const zipBytes = await fs.readFile(zipPath);
  if (zipBytes.byteLength > config.maxZipBytes) {
    throw Object.assign(new Error('ZIP exceeds size limit'), { code: 'ZIP_TOO_LARGE' });
  }

  const reader = new ZipReader(new BlobReader(new Blob([zipBytes])), {
    password: shareCode,
    checkPassword: true,
  });

  try {
    const entries = await reader.getEntries();
    if (!entries.length) {
      throw Object.assign(new Error('ZIP is empty'), { code: 'ZIP_EMPTY' });
    }
    if (entries.length > config.maxZipEntries) {
      throw Object.assign(new Error('ZIP has too many entries'), { code: 'ZIP_BOMB' });
    }

    let totalUncompressed = 0;
    let xmlEntry = null;

    for (const entry of entries) {
      const name = entry.filename.replace(/\\/g, '/');
      if (name.includes('..') || path.isAbsolute(name) || name.startsWith('/')) {
        throw Object.assign(new Error('ZIP Slip path rejected'), { code: 'ZIP_SLIP' });
      }
      if (entry.directory) continue;

      const size = Number(entry.uncompressedSize || 0);
      totalUncompressed += size;
      if (totalUncompressed > config.maxUncompressedBytes) {
        throw Object.assign(new Error('Uncompressed ZIP payload too large'), {
          code: 'ZIP_BOMB',
        });
      }

      if (/\.xml$/i.test(name)) {
        if (xmlEntry) {
          throw Object.assign(new Error('Multiple XML files in ZIP'), {
            code: 'ZIP_INVALID',
          });
        }
        xmlEntry = entry;
      }
    }

    if (!xmlEntry) {
      throw Object.assign(new Error('No XML found in ZIP'), { code: 'ZIP_NO_XML' });
    }

    let xmlBytes;
    try {
      xmlBytes = await xmlEntry.getData(new Uint8ArrayWriter(), {
        password: shareCode,
      });
    } catch (err) {
      throw Object.assign(new Error('Incorrect Share Code or encrypted ZIP cannot be opened'), {
        code: 'BAD_SHARE_CODE',
        cause: err,
      });
    }

    if (xmlBytes.byteLength > config.maxXmlBytes) {
      throw Object.assign(new Error('XML exceeds size limit'), { code: 'XML_TOO_LARGE' });
    }

    return Buffer.from(xmlBytes);
  } finally {
    await reader.close();
  }
}

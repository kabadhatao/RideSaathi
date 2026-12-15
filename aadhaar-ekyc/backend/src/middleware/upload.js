import fs from 'node:fs';
import multer from 'multer';
import path from 'node:path';
import { v4 as uuidv4 } from 'uuid';
import { config } from '../config.js';

if (!fs.existsSync(config.tmpDir)) {
  fs.mkdirSync(config.tmpDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination(_req, _file, cb) {
    cb(null, config.tmpDir);
  },
  filename(_req, file, cb) {
    const safeExt = path.extname(file.originalname || '').toLowerCase() === '.zip'
      ? '.zip'
      : '.bin';
    cb(null, `${uuidv4()}${safeExt}`);
  },
});

function fileFilter(_req, file, cb) {
  const okMime =
    file.mimetype === 'application/zip' ||
    file.mimetype === 'application/x-zip-compressed' ||
    file.mimetype === 'application/octet-stream';
  const okName = /\.zip$/i.test(file.originalname || '');
  if (!okMime && !okName) {
    return cb(Object.assign(new Error('Only ZIP uploads are allowed'), { code: 'BAD_FILE' }));
  }
  return cb(null, true);
}

export const uploadOfflineZip = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: config.maxZipBytes,
    files: 1,
  },
}).single('zipFile');

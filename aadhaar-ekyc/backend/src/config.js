import dotenv from 'dotenv';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

dotenv.config();

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');

function intEnv(name, fallback) {
  const v = Number.parseInt(process.env[name] ?? '', 10);
  return Number.isFinite(v) ? v : fallback;
}

export const config = {
  nodeEnv: process.env.NODE_ENV || 'development',
  port: intEnv('PORT', 4000),
  mongoUri: process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/aadhaar_ekyc_demo',
  apiKey: process.env.API_KEY || 'dev-api-key-change-me',
  corsOrigin: process.env.CORS_ORIGIN || 'http://localhost:5173',
  certsDir: process.env.UIDAI_CERTS_DIR
    ? path.resolve(process.env.UIDAI_CERTS_DIR)
    : path.join(rootDir, 'certs'),
  tmpDir: path.join(rootDir, 'tmp'),
  maxZipBytes: intEnv('MAX_ZIP_BYTES', 2 * 1024 * 1024),
  maxXmlBytes: intEnv('MAX_XML_BYTES', 1 * 1024 * 1024),
  maxUncompressedBytes: intEnv('MAX_UNCOMPRESSED_BYTES', 3 * 1024 * 1024),
  maxZipEntries: intEnv('MAX_ZIP_ENTRIES', 5),
  /** Reject Offline XML whose referenceId timestamp is older than this many days. */
  maxDocumentAgeDays: intEnv('MAX_DOCUMENT_AGE_DAYS', 3),
  rateLimitWindowMs: intEnv('RATE_LIMIT_WINDOW_MS', 15 * 60 * 1000),
  rateLimitMax: intEnv('RATE_LIMIT_MAX', 60),
  httpsKeyPath: process.env.HTTPS_KEY_PATH || '',
  httpsCertPath: process.env.HTTPS_CERT_PATH || '',
  /** When true, use in-memory store instead of MongoDB (tests / offline demos). */
  useMemoryDb: process.env.USE_MEMORY_DB === '1' || process.env.USE_MEMORY_DB === 'true',
};

export default config;

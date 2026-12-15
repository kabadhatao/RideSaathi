import fs from 'node:fs';
import http from 'node:http';
import https from 'node:https';
import mongoose from 'mongoose';
import { config } from './config.js';
import { createApp } from './app.js';
import { logInfo, logError } from './utils/logger.js';
import { loadTrustedCertificates } from './services/signatureService.js';

async function main() {
  fs.mkdirSync(config.tmpDir, { recursive: true });
  fs.mkdirSync(config.certsDir, { recursive: true });

  const trusted = loadTrustedCertificates();
  logInfo('trust_store_loaded', { count: trusted.length, dir: 'certs' });

  if (config.useMemoryDb) {
    logInfo('memory_db_enabled', { note: 'USE_MEMORY_DB=1 — not for production' });
  } else {
    await mongoose.connect(config.mongoUri);
    logInfo('mongodb_connected');
  }

  const app = createApp();
  let server;

  if (config.httpsKeyPath && config.httpsCertPath) {
    const key = fs.readFileSync(config.httpsKeyPath);
    const cert = fs.readFileSync(config.httpsCertPath);
    server = https.createServer({ key, cert }, app);
    server.listen(config.port, () => {
      logInfo('https_listening', { port: config.port });
    });
  } else {
    server = http.createServer(app);
    server.listen(config.port, () => {
      logInfo('http_listening', {
        port: config.port,
        note: 'Set HTTPS_KEY_PATH + HTTPS_CERT_PATH for TLS (recommended in production)',
      });
    });
  }
}

main().catch((err) => {
  logError('startup_failed', { message: err.message });
  process.exit(1);
});

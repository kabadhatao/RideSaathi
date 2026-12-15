import fs from 'node:fs';
import path from 'node:path';
import request from 'supertest';
import { createApp } from '../../src/app.js';
import { config } from '../../src/config.js';
import { memoryDb } from '../../src/models/memoryDb.js';
import {
  generateAllFixtures,
  fixturesDir,
  certsDir,
  DEMO_SHARE_CODE,
} from '../helpers/generateFixtures.js';

let app;

beforeAll(async () => {
  config.certsDir = certsDir;
  config.apiKey = 'test-api-key';
  config.maxDocumentAgeDays = 3;
  config.useMemoryDb = true;
  await generateAllFixtures();
  memoryDb.reset();
  app = createApp();
}, 180000);

beforeEach(() => {
  memoryDb.reset();
});

function auth() {
  return { 'X-API-Key': 'test-api-key' };
}

describe('POST /api/kyc/offline-xml/upload', () => {
  test('rejects unauthorized requests', async () => {
    const res = await request(app).post('/api/kyc/offline-xml/upload');
    expect(res.status).toBe(401);
  });

  test('valid signed ZIP + share code + consent → VERIFIED (synthetic demo cert)', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'valid_signed.zip'));

    expect(res.status).toBe(200);
    expect(res.body.verificationStatus).toBe('VERIFIED');
    expect(res.body.referenceId).toBeTruthy();

    const status = await request(app)
      .get(`/api/kyc/status/${res.body.referenceId}`)
      .set(auth());
    expect(status.body.verificationStatus).toBe('VERIFIED');
    expect(status.body.signatureValid).toBe(true);

    const details = await request(app)
      .get(`/api/kyc/details/${res.body.referenceId}`)
      .set(auth());
    expect(details.body.name).toBe('Asha Verma');
    expect(details.body).not.toHaveProperty('shareCode');
  });

  test('incorrect share code → FAILED', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', '0000')
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'valid_signed.zip'));

    expect(res.status).toBe(422);
    expect(res.body.verificationStatus).toBe('FAILED');
    expect(String(res.body.failureReason)).toMatch(/share code/i);
  });

  test('modified XML → FAILED (invalid signature)', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'modified_xml.zip'));

    expect(res.status).toBe(422);
    expect(res.body.verificationStatus).toBe('FAILED');
  });

  test('untrusted certificate signer → FAILED', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'untrusted_cert.zip'));

    expect(res.status).toBe(422);
    expect(res.body.verificationStatus).toBe('FAILED');
  });

  test('expired / stale Offline document → FAILED', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'expired_document.zip'));

    expect(res.status).toBe(422);
    expect(res.body.verificationStatus).toBe('FAILED');
    expect(String(res.body.failureReason)).toMatch(/stale|older|fresh/i);
  });

  test('invalid XML → FAILED', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'invalid_xml.zip'));

    expect(res.status).toBe(422);
    expect(res.body.verificationStatus).toBe('FAILED');
  });

  test('missing consent → validation error', async () => {
    const res = await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .attach('zipFile', path.join(fixturesDir, 'valid_signed.zip'));

    expect(res.status).toBe(400);
  });
});

describe('temp file hygiene', () => {
  test('uploaded ZIP is removed from tmp after processing', async () => {
    fs.mkdirSync(config.tmpDir, { recursive: true });
    const before = fs.readdirSync(config.tmpDir).filter((f) => f.endsWith('.zip'));
    await request(app)
      .post('/api/kyc/offline-xml/upload')
      .set(auth())
      .field('shareCode', DEMO_SHARE_CODE)
      .field('consent', 'true')
      .attach('zipFile', path.join(fixturesDir, 'valid_signed.zip'));
    const after = fs.readdirSync(config.tmpDir).filter((f) => f.endsWith('.zip'));
    expect(after.length).toBeLessThanOrEqual(before.length);
  });
});

import fs from 'node:fs';
import path from 'node:path';
import {
  generateAllFixtures,
  fixturesDir,
  certsDir,
  buildUnsignedXml,
  signXml,
  makeReferenceId,
} from '../helpers/generateFixtures.js';
import {
  verifyXmlSignature,
  validateDocumentFreshness,
  loadTrustedCertificates,
} from '../../src/services/signatureService.js';
import { parseOfflineKycXml } from '../../src/services/xmlParser.js';
import { config } from '../../src/config.js';

beforeAll(async () => {
  config.certsDir = certsDir;
  await generateAllFixtures();
}, 120000);

describe('Offline XML signature verification (synthetic — NOT genuine Aadhaar)', () => {
  test('valid signed XML verifies against pinned demo trust cert', () => {
    const xml = fs.readFileSync(path.join(fixturesDir, 'valid_signed.xml'), 'utf8');
    const result = verifyXmlSignature(xml);
    expect(result.valid).toBe(true);
    expect(result.certificateTrusted).toBe(true);
  });

  test('modified XML fails signature check', () => {
    const xml = fs.readFileSync(path.join(fixturesDir, 'modified.xml'), 'utf8');
    expect(() => verifyXmlSignature(xml)).toThrow(/signature/i);
  });

  test('unsigned XML is rejected', () => {
    const xml = buildUnsignedXml({ referenceId: makeReferenceId() });
    expect(() => verifyXmlSignature(xml)).toThrow(/missing/i);
  });

  test('untrusted signer certificate is rejected', () => {
    const xml = fs.readFileSync(path.join(fixturesDir, 'valid_signed.xml'), 'utf8');
    // Re-sign conceptually: load untrusted zip's xml by signing with other key already in fixture file
    const untrustedZipXmlPath = path.join(fixturesDir, 'untrusted_signed.xml');
    // Extract from regenerating: read private/untrusted and create
    const untrustedKey = fs.readFileSync(path.join(fixturesDir, 'untrusted_private.pem'), 'utf8');
    const untrustedCert = fs.readFileSync(path.join(fixturesDir, 'untrusted_signer.pem'), 'utf8');
    const signed = signXml(
      buildUnsignedXml({ referenceId: makeReferenceId() }),
      untrustedKey,
      untrustedCert,
    );
    fs.writeFileSync(untrustedZipXmlPath, signed);
    expect(() => verifyXmlSignature(signed)).toThrow(/untrusted|failed|signature/i);
  });

  test('empty trust store refuses VERIFIED path', () => {
    const original = config.certsDir;
    config.certsDir = path.join(fixturesDir, 'empty-certs-dir');
    fs.mkdirSync(config.certsDir, { recursive: true });
    const xml = fs.readFileSync(path.join(fixturesDir, 'valid_signed.xml'), 'utf8');
    expect(() => verifyXmlSignature(xml)).toThrow(/No trusted UIDAI certificates configured/i);
    config.certsDir = original;
  });

  test('stale referenceId is rejected as expired document', () => {
    const stale = makeReferenceId('1111', new Date(Date.now() - 10 * 24 * 3600 * 1000));
    expect(() => validateDocumentFreshness(stale, 3)).toThrow(/older/i);
  });

  test('fresh referenceId passes freshness check', () => {
    const fresh = makeReferenceId('1111', new Date());
    const r = validateDocumentFreshness(fresh, 3);
    expect(r.fresh).toBe(true);
  });

  test('parser extracts fields from OfflinePaperlessKyc', () => {
    const xml = fs.readFileSync(path.join(fixturesDir, 'valid_signed.xml'), 'utf8');
    const parsed = parseOfflineKycXml(Buffer.from(xml, 'utf8'));
    expect(parsed.name).toBe('Asha Verma');
    expect(parsed.gender).toBe('M');
    expect(parsed.aadhaarLast4).toHaveLength(4);
  });

  test('XXE entity declarations are rejected', () => {
    const evil = `<?xml version="1.0"?>
<!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]>
<OfflinePaperlessKyc referenceId="${makeReferenceId()}" version="1.0"><Poi name="&xxe;"/></OfflinePaperlessKyc>`;
    expect(() => parseOfflineKycXml(Buffer.from(evil))).toThrow(/entity/i);
  });

  test('trusted certs load from certs directory', () => {
    config.certsDir = certsDir;
    expect(fs.existsSync(path.join(certsDir, 'demo_trusted.pem'))).toBe(true);
    const certs = loadTrustedCertificates();
    expect(certs.length).toBeGreaterThan(0);
  });
});

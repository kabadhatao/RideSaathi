/**
 * SYNTHETIC Offline e-KYC fixtures for tests.
 * Signed by a local demo certificate — NOT UIDAI. Never treat as genuine Aadhaar verification.
 */
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { SignedXml } from 'xml-crypto';
import { BlobWriter, ZipWriter, TextReader, configure } from '@zip.js/zip.js';

configure({ useWebWorkers: false });

const __dirname = path.dirname(fileURLToPath(import.meta.url));
export const fixturesDir = path.resolve(__dirname, '../fixtures');
export const certsDir = path.resolve(__dirname, '../../certs');
export const DEMO_SHARE_CODE = '1947';

export function makeReferenceId(last4 = '1234', when = new Date()) {
  const pad = (n, l = 2) => String(n).padStart(l, '0');
  return (
    `${last4}${when.getUTCFullYear()}${pad(when.getUTCMonth() + 1)}${pad(when.getUTCDate())}` +
    `${pad(when.getUTCHours())}${pad(when.getUTCMinutes())}${pad(when.getUTCSeconds())}` +
    `${pad(when.getUTCMilliseconds(), 3)}`
  );
}

export function generateDemoKeypair() {
  return crypto.generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  });
}

export function writeSelfSignedCert(privateKeyPem, certOutPath, cn, extraArgs = []) {
  const tmp = fs.mkdtempSync(path.join(fixturesDir, 'ssl-'));
  const keyFile = path.join(tmp, 'key.pem');
  fs.writeFileSync(keyFile, privateKeyPem);
  execFileSync(
    'openssl',
    [
      'req',
      '-new',
      '-x509',
      '-key',
      keyFile,
      '-out',
      certOutPath,
      '-days',
      '825',
      '-subj',
      `/CN=${cn}/O=RideSaathi Demo/C=IN`,
      ...extraArgs,
    ],
    { stdio: 'pipe' },
  );
  fs.rmSync(tmp, { recursive: true, force: true });
  return fs.readFileSync(certOutPath, 'utf8');
}

export function buildUnsignedXml({
  name = 'Demo User',
  dob = '01-01-1990',
  gender = 'M',
  referenceId = makeReferenceId(),
  photo = '',
} = {}) {
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<OfflinePaperlessKyc referenceId="${referenceId}" version="1.0">
  <Poi dob="${dob}" gender="${gender}" name="${name}"/>
  <Poa careof="S/O Demo" country="India" dist="Bengaluru" house="12" loc="Demo Nagar" pc="560001" state="Karnataka" vtc="Bengaluru"/>
  <Pht>${photo}</Pht>
</OfflinePaperlessKyc>`;
}

export function signXml(xml, privateKeyPem, publicCertPem) {
  const sig = new SignedXml({
    privateKey: privateKeyPem,
    publicCert: publicCertPem,
  });
  sig.addReference({
    xpath: '/*',
    transforms: [
      'http://www.w3.org/2000/09/xmldsig#enveloped-signature',
      'http://www.w3.org/2001/10/xml-exc-c14n#',
    ],
    digestAlgorithm: 'http://www.w3.org/2001/04/xmlenc#sha256',
  });
  sig.signatureAlgorithm = 'http://www.w3.org/2001/04/xmldsig-more#rsa-sha256';
  sig.canonicalizationAlgorithm = 'http://www.w3.org/2001/10/xml-exc-c14n#';
  sig.computeSignature(xml, {
    location: { reference: '/*', action: 'append' },
  });
  return sig.getSignedXml();
}

export async function zipXmlWithShareCode(xmlString, shareCode, outPath) {
  const blobWriter = new BlobWriter('application/zip');
  const writer = new ZipWriter(blobWriter, {
    password: shareCode,
    encryptionStrength: 3,
  });
  await writer.add('offlineaadhaar.xml', new TextReader(xmlString), {
    password: shareCode,
    encryptionStrength: 3,
  });
  await writer.close();
  const blob = await blobWriter.getData();
  fs.writeFileSync(outPath, Buffer.from(await blob.arrayBuffer()));
  return outPath;
}

export async function generateAllFixtures() {
  fs.mkdirSync(certsDir, { recursive: true });
  fs.mkdirSync(fixturesDir, { recursive: true });

  const trustedKeys = generateDemoKeypair();
  const untrustedKeys = generateDemoKeypair();

  const trustedCertPath = path.join(certsDir, 'demo_trusted.pem');
  const untrustedCertPath = path.join(fixturesDir, 'untrusted_signer.pem');
  const expiredCertPath = path.join(fixturesDir, 'expired_cert.pem');

  const trustedCertPem = writeSelfSignedCert(
    trustedKeys.privateKey,
    trustedCertPath,
    'RideSaathi-Demo-Trust-NOT-UIDAI',
  );
  const untrustedCertPem = writeSelfSignedCert(
    untrustedKeys.privateKey,
    untrustedCertPath,
    'Untrusted-Demo-Signer',
  );

  // Expired certificate (OpenSSL 3 not_before / not_after)
  try {
    const tmp = fs.mkdtempSync(path.join(fixturesDir, 'exp-'));
    const keyFile = path.join(tmp, 'key.pem');
    fs.writeFileSync(keyFile, trustedKeys.privateKey);
    execFileSync(
      'openssl',
      [
        'req',
        '-new',
        '-x509',
        '-key',
        keyFile,
        '-out',
        expiredCertPath,
        '-subj',
        '/CN=Expired-Demo/O=RideSaathi Demo/C=IN',
        '-not_before',
        '20200101000000Z',
        '-not_after',
        '20200102000000Z',
      ],
      { stdio: 'pipe' },
    );
    fs.rmSync(tmp, { recursive: true, force: true });
  } catch {
    fs.writeFileSync(
      path.join(fixturesDir, 'expired_cert.note.txt'),
      'OpenSSL could not create dated cert; document-expiry tests still cover stale XML.',
    );
  }

  fs.writeFileSync(path.join(fixturesDir, 'trusted_private.pem'), trustedKeys.privateKey);
  fs.writeFileSync(path.join(fixturesDir, 'untrusted_private.pem'), untrustedKeys.privateKey);

  const freshRef = makeReferenceId('4321', new Date());
  const staleRef = makeReferenceId(
    '4321',
    new Date(Date.now() - 10 * 24 * 3600 * 1000),
  );

  const validXml = signXml(
    buildUnsignedXml({ name: 'Asha Verma', referenceId: freshRef }),
    trustedKeys.privateKey,
    trustedCertPem,
  );
  const modifiedXml = validXml.replace('Asha Verma', 'Attacker Name');
  const untrustedXml = signXml(
    buildUnsignedXml({ name: 'Asha Verma', referenceId: freshRef }),
    untrustedKeys.privateKey,
    untrustedCertPem,
  );
  const expiredDocXml = signXml(
    buildUnsignedXml({ name: 'Asha Verma', referenceId: staleRef }),
    trustedKeys.privateKey,
    trustedCertPem,
  );
  const unsignedXml = buildUnsignedXml({ name: 'Asha Verma', referenceId: freshRef });
  const invalidXml = '<not-offline>broken</not-offline>';

  await zipXmlWithShareCode(validXml, DEMO_SHARE_CODE, path.join(fixturesDir, 'valid_signed.zip'));
  await zipXmlWithShareCode(modifiedXml, DEMO_SHARE_CODE, path.join(fixturesDir, 'modified_xml.zip'));
  await zipXmlWithShareCode(untrustedXml, DEMO_SHARE_CODE, path.join(fixturesDir, 'untrusted_cert.zip'));
  await zipXmlWithShareCode(expiredDocXml, DEMO_SHARE_CODE, path.join(fixturesDir, 'expired_document.zip'));
  await zipXmlWithShareCode(unsignedXml, DEMO_SHARE_CODE, path.join(fixturesDir, 'unsigned.zip'));
  await zipXmlWithShareCode(invalidXml, DEMO_SHARE_CODE, path.join(fixturesDir, 'invalid_xml.zip'));

  fs.writeFileSync(path.join(fixturesDir, 'valid_signed.xml'), validXml);
  fs.writeFileSync(path.join(fixturesDir, 'modified.xml'), modifiedXml);
  fs.writeFileSync(
    path.join(fixturesDir, 'README.md'),
    `# Synthetic fixtures\n\nDemo-only. Signed by local cert, **not** UIDAI.\nShare code: \`${DEMO_SHARE_CODE}\`\n`,
  );

  return { trustedCertPem, untrustedCertPem, trustedKeys, untrustedKeys };
}

const isDirect =
  process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isDirect) {
  generateAllFixtures()
    .then(() => console.log('Fixtures OK'))
    .catch((e) => {
      console.error(e);
      process.exit(1);
    });
}

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { SignedXml } from 'xml-crypto';
import xpath from 'xpath';
import { DOMParser } from '@xmldom/xmldom';
import { config } from '../config.js';
import { logWarn } from '../utils/logger.js';

/**
 * Load pinned UIDAI (or demo) trust-store certificates from disk.
 * Certificates embedded inside uploaded XML are NEVER trusted.
 */
export function loadTrustedCertificates() {
  if (!fs.existsSync(config.certsDir)) {
    return [];
  }
  const files = fs
    .readdirSync(config.certsDir)
    .filter((f) => /\.(cer|crt|pem)$/i.test(f));

  const certs = [];
  for (const file of files) {
    const full = path.join(config.certsDir, file);
    try {
      const raw = fs.readFileSync(full);
      const pem = toPem(raw);
      const x509 = new crypto.X509Certificate(pem);
      certs.push({ file, pem, x509 });
    } catch (err) {
      logWarn('cert_load_skipped', { file, reason: err.message });
    }
  }
  return certs;
}

function toPem(buf) {
  const asString = buf.toString('utf8');
  if (asString.includes('BEGIN CERTIFICATE')) return asString;
  const b64 = buf.toString('base64').replace(/(.{64})/g, '$1\n');
  return `-----BEGIN CERTIFICATE-----\n${b64}\n-----END CERTIFICATE-----\n`;
}

export function assertCertificateCurrentlyValid(x509, now = new Date()) {
  const notBefore = new Date(x509.validFrom);
  const notAfter = new Date(x509.validTo);
  if (now < notBefore || now > notAfter) {
    throw Object.assign(new Error('Trusted certificate is outside validity window'), {
      code: 'CERT_EXPIRED',
      notBefore: notBefore.toISOString(),
      notAfter: notAfter.toISOString(),
    });
  }
}

/**
 * Cryptographically verify Offline e-KYC XML signature against pinned trust store.
 * Returns VERIFIED-ready only when a trusted cert validates the signature.
 */
export function verifyXmlSignature(xmlString) {
  const trusted = loadTrustedCertificates();
  if (!trusted.length) {
    throw Object.assign(
      new Error(
        'No trusted UIDAI certificates configured. Place official .cer files in backend/certs (see docs/UIDAI_CERTIFICATES.md). Signature verification incomplete — will not return VERIFIED.',
      ),
      { code: 'TRUST_STORE_EMPTY' },
    );
  }

  const doc = new DOMParser().parseFromString(xmlString, 'text/xml');
  const select = xpath.useNamespaces({
    ds: 'http://www.w3.org/2000/09/xmldsig#',
  });
  const nodes =
    select('//*[local-name()="Signature"]', doc) ||
    [];

  if (!nodes.length) {
    throw Object.assign(new Error('XML digital signature missing'), {
      code: 'SIGNATURE_MISSING',
    });
  }
  if (nodes.length > 1) {
    throw Object.assign(new Error('Multiple XML signatures are not allowed'), {
      code: 'SIGNATURE_INVALID',
    });
  }

  const signatureNode = nodes[0];
  const errors = [];

  for (const cert of trusted) {
    try {
      assertCertificateCurrentlyValid(cert.x509);

      // CRITICAL: never use KeyInfo / embedded cert from the uploaded XML.
      const sig = new SignedXml({
        publicCert: cert.pem,
        getCertFromKeyInfo: () => null,
      });
      sig.loadSignature(signatureNode);
      const ok = sig.checkSignature(xmlString);
      if (ok === true) {
        return {
          valid: true,
          certificateTrusted: true,
          trustedCertFile: cert.file,
          certSubject: cert.x509.subject,
          certNotAfter: cert.x509.validTo,
        };
      }
      errors.push(`${cert.file}: signature check returned false`);
    } catch (err) {
      errors.push(`${cert.file}: ${err.message}`);
    }
  }

  throw Object.assign(
    new Error(
      `XML signature failed trust validation. Modified XML, wrong key, or untrusted signer. Details: ${errors.join(' | ')}`,
    ),
    { code: 'SIGNATURE_INVALID' },
  );
}

/**
 * referenceId = last4(Aadhaar) + YYYYMMDDHHMMSSmmm
 * Reject stale Offline XML downloads.
 */
export function validateDocumentFreshness(uidaiReferenceId, maxAgeDays = config.maxDocumentAgeDays) {
  if (!uidaiReferenceId || uidaiReferenceId.length < 18) {
    throw Object.assign(new Error('Invalid Offline referenceId'), {
      code: 'REFERENCE_INVALID',
    });
  }
  const ts = uidaiReferenceId.slice(4);
  // YYYYMMDDHHMMSSmmm (17+)
  const y = Number(ts.slice(0, 4));
  const mo = Number(ts.slice(4, 6));
  const d = Number(ts.slice(6, 8));
  const h = Number(ts.slice(8, 10));
  const mi = Number(ts.slice(10, 12));
  const s = Number(ts.slice(12, 14));
  const ms = Number(ts.slice(14, 17) || '0');
  const generatedAt = new Date(Date.UTC(y, mo - 1, d, h, mi, s, ms));
  if (Number.isNaN(generatedAt.getTime())) {
    throw Object.assign(new Error('Could not parse Offline XML timestamp'), {
      code: 'REFERENCE_INVALID',
    });
  }
  const ageMs = Date.now() - generatedAt.getTime();
  const maxMs = maxAgeDays * 24 * 60 * 60 * 1000;
  if (ageMs > maxMs) {
    throw Object.assign(
      new Error(
        `Offline e-KYC XML is older than ${maxAgeDays} day(s). Download a fresh file from UIDAI.`,
      ),
      { code: 'DOCUMENT_EXPIRED', generatedAt: generatedAt.toISOString() },
    );
  }
  if (ageMs < -60 * 60 * 1000) {
    throw Object.assign(new Error('Offline XML timestamp is in the future'), {
      code: 'REFERENCE_INVALID',
    });
  }
  return { fresh: true, generatedAt };
}

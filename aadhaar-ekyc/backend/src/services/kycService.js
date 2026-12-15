import { v4 as uuidv4 } from 'uuid';
import { AadhaarKyc } from '../models/AadhaarKyc.js';
import { memoryDb } from '../models/memoryDb.js';
import { config } from '../config.js';
import { extractOfflineXmlFromZip } from './zipService.js';
import { parseOfflineKycXml } from './xmlParser.js';
import {
  verifyXmlSignature,
  validateDocumentFreshness,
} from './signatureService.js';
import { safeUnlink } from '../utils/cleanup.js';
import { logInfo, logError } from '../utils/logger.js';

function store() {
  return config.useMemoryDb ? memoryDb : AadhaarKyc;
}

/**
 * Full Offline XML e-KYC pipeline.
 * Never returns VERIFIED unless signature + trust + freshness all pass.
 */
export async function processOfflineXmlUpload({
  zipPath,
  shareCode,
  consent,
}) {
  const referenceId = uuidv4();
  const consentTimestamp = new Date();

  const record = await store().create({
    referenceId,
    verificationStatus: 'PENDING',
    consentTimestamp,
  });

  try {
    if (consent !== true && consent !== 'true') {
      throw Object.assign(new Error('Explicit user consent is required'), {
        code: 'CONSENT_REQUIRED',
      });
    }

    const xmlBuffer = await extractOfflineXmlFromZip(zipPath, shareCode);
    const parsed = parseOfflineKycXml(xmlBuffer);

    const freshness = validateDocumentFreshness(parsed.uidaiReferenceId);
    const signature = verifyXmlSignature(parsed.xmlString);

    // Hard gate — incomplete verification must never mark VERIFIED.
    if (!signature.valid || !signature.certificateTrusted || !freshness.fresh) {
      throw Object.assign(new Error('Signature verification incomplete'), {
        code: 'SIGNATURE_INCOMPLETE',
      });
    }

    record.verificationStatus = 'VERIFIED';
    record.name = parsed.name;
    record.gender = parsed.gender;
    record.dateOfBirth = parsed.dateOfBirth;
    record.aadhaarLast4 = parsed.aadhaarLast4;
    record.addressSummary = parsed.addressSummary;
    record.photographBase64 = parsed.photographBase64;
    record.photoMimeHint = parsed.photoMimeHint;
    record.uidaiReferenceId = parsed.uidaiReferenceId;
    record.signatureValid = true;
    record.certificateTrusted = true;
    record.documentFresh = true;
    record.verificationTimestamp = new Date();
    record.failureReason = null;
    await record.save();

    logInfo('kyc_verified', { referenceId });
    return record;
  } catch (err) {
    record.verificationStatus = 'FAILED';
    record.signatureValid = false;
    record.certificateTrusted = false;
    record.documentFresh = false;
    record.verificationTimestamp = new Date();
    record.failureReason = publicFailureReason(err);
    await record.save();
    logError('kyc_failed', { referenceId, code: err.code || 'UNKNOWN' });
    return record;
  } finally {
    await safeUnlink(zipPath);
  }
}

export async function getKycStatus(referenceId) {
  const doc = await store().findOne({ referenceId });
  if (!doc) {
    const err = new Error('KYC reference not found');
    err.code = 'NOT_FOUND';
    err.status = 404;
    throw err;
  }
  return doc.toPublicStatus();
}

export async function getKycDetails(referenceId) {
  const doc = await store().findOne({ referenceId });
  if (!doc) {
    const err = new Error('KYC reference not found');
    err.code = 'NOT_FOUND';
    err.status = 404;
    throw err;
  }
  return doc.toPublicDetails();
}

function publicFailureReason(err) {
  const map = {
    CONSENT_REQUIRED: 'Consent is required to process Offline e-KYC.',
    BAD_SHARE_CODE: 'Incorrect Share Code or ZIP could not be decrypted.',
    ZIP_TOO_LARGE: 'Uploaded ZIP exceeds size limit.',
    ZIP_BOMB: 'ZIP rejected by safety limits.',
    ZIP_SLIP: 'ZIP path traversal rejected.',
    ZIP_EMPTY: 'ZIP archive is empty.',
    ZIP_NO_XML: 'ZIP does not contain an Offline e-KYC XML file.',
    ZIP_INVALID: 'ZIP structure is invalid.',
    XML_TOO_LARGE: 'XML exceeds size limit.',
    XML_PARSE: 'XML could not be parsed.',
    XML_INVALID: 'XML is not a valid OfflinePaperlessKyc document.',
    XXE_REJECTED: 'XML rejected for security (entity declarations).',
    TRUST_STORE_EMPTY:
      'Server trust store empty — configure official UIDAI certificates. Verification incomplete.',
    SIGNATURE_MISSING: 'XML digital signature is missing.',
    SIGNATURE_INVALID: 'XML signature invalid, modified, or untrusted.',
    SIGNATURE_INCOMPLETE: 'Signature verification incomplete — not verified.',
    CERT_EXPIRED: 'Pinned certificate is expired or not yet valid.',
    DOCUMENT_EXPIRED: 'Offline e-KYC XML is stale. Download a fresh file.',
    REFERENCE_INVALID: 'Offline referenceId is invalid.',
  };
  return map[err.code] || 'Verification failed.';
}

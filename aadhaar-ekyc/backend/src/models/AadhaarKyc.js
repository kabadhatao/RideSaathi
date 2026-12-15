import mongoose from 'mongoose';

/**
 * Persists only verification metadata + permitted display fields.
 * Never stores full Aadhaar number, Share Code, or original XML.
 */
const aadhaarKycSchema = new mongoose.Schema(
  {
    referenceId: {
      type: String,
      required: true,
      unique: true,
      index: true,
    },
    verificationStatus: {
      type: String,
      enum: ['PENDING', 'VERIFIED', 'FAILED'],
      default: 'PENDING',
      index: true,
    },
    name: { type: String, default: null },
    gender: { type: String, default: null },
    dateOfBirth: { type: String, default: null },
    /** Masked last-4 from Offline referenceId only (not full Aadhaar). */
    aadhaarLast4: { type: String, default: null },
    addressSummary: { type: String, default: null },
    /** Base64 photo when verified (JP2/JPEG). Optional display field. */
    photographBase64: { type: String, default: null },
    photoMimeHint: { type: String, default: null },
    uidaiReferenceId: { type: String, default: null },
    signatureValid: { type: Boolean, default: false },
    certificateTrusted: { type: Boolean, default: false },
    documentFresh: { type: Boolean, default: false },
    consentTimestamp: { type: Date, required: true },
    verificationTimestamp: { type: Date, default: null },
    failureReason: { type: String, default: null },
  },
  {
    timestamps: true,
    versionKey: false,
  },
);

aadhaarKycSchema.methods.toPublicStatus = function toPublicStatus() {
  return {
    referenceId: this.referenceId,
    verificationStatus: this.verificationStatus,
    verificationTimestamp: this.verificationTimestamp,
    failureReason: this.verificationStatus === 'FAILED' ? this.failureReason : undefined,
    signatureValid: this.signatureValid,
    certificateTrusted: this.certificateTrusted,
    documentFresh: this.documentFresh,
  };
};

aadhaarKycSchema.methods.toPublicDetails = function toPublicDetails() {
  if (this.verificationStatus !== 'VERIFIED') {
    return this.toPublicStatus();
  }
  return {
    ...this.toPublicStatus(),
    name: this.name,
    gender: this.gender,
    dateOfBirth: this.dateOfBirth,
    aadhaarLast4: this.aadhaarLast4,
    addressSummary: this.addressSummary,
    photographBase64: this.photographBase64,
    photoMimeHint: this.photoMimeHint,
    uidaiReferenceId: this.uidaiReferenceId,
    consentTimestamp: this.consentTimestamp,
  };
};

export const AadhaarKyc =
  mongoose.models.AadhaarKyc || mongoose.model('AadhaarKyc', aadhaarKycSchema);

export default AadhaarKyc;

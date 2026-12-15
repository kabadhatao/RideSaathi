/**
 * In-memory stand-in for MongoDB during tests when mongod / MemoryServer is unavailable.
 * Not for production.
 */
const records = new Map();

export const memoryDb = {
  reset() {
    records.clear();
  },
  async create(doc) {
    const row = {
      ...doc,
      createdAt: new Date(),
      updatedAt: new Date(),
      async save() {
        this.updatedAt = new Date();
        records.set(this.referenceId, this);
        return this;
      },
      toPublicStatus() {
        return {
          referenceId: this.referenceId,
          verificationStatus: this.verificationStatus,
          verificationTimestamp: this.verificationTimestamp,
          failureReason:
            this.verificationStatus === 'FAILED' ? this.failureReason : undefined,
          signatureValid: this.signatureValid,
          certificateTrusted: this.certificateTrusted,
          documentFresh: this.documentFresh,
        };
      },
      toPublicDetails() {
        if (this.verificationStatus !== 'VERIFIED') return this.toPublicStatus();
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
      },
    };
    records.set(row.referenceId, row);
    return row;
  },
  async findOne({ referenceId }) {
    return records.get(referenceId) || null;
  },
};

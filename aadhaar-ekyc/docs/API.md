# REST API — Aadhaar Offline XML e-KYC

Base URL: `http://localhost:4000` (or HTTPS when configured)

Authentication: send API key on every KYC route.

- Header `X-API-Key: <API_KEY>`
- or `Authorization: Bearer <API_KEY>`

---

## `GET /health`

Health check (no auth).

**Response**

```json
{ "ok": true, "service": "aadhaar-offline-ekyc", "ts": "..." }
```

---

## `POST /api/kyc/offline-xml/upload`

Upload Offline e-KYC ZIP + Share Code + consent.

**Content-Type:** `multipart/form-data`

| Field | Type | Required | Notes |
|-------|------|----------|-------|
| `zipFile` | file | yes | `.zip` from UIDAI Offline e-KYC |
| `shareCode` | string | yes | Exactly 4 alphanumeric characters |
| `consent` | string/bool | yes | Must be `true` |

**Success `200`**

```json
{
  "referenceId": "uuid",
  "verificationStatus": "VERIFIED",
  "failureReason": null,
  "verificationTimestamp": "..."
}
```

**Failed verification `422`**

```json
{
  "referenceId": "uuid",
  "verificationStatus": "FAILED",
  "failureReason": "Incorrect Share Code or ZIP could not be decrypted.",
  "verificationTimestamp": "..."
}
```

**Notes**

- Server never returns `VERIFIED` unless XML signature verifies against a **pinned** trust-store certificate, certificate validity passes, and Offline `referenceId` freshness passes.
- Uploaded ZIP is deleted after processing.
- Share Code and raw XML are not persisted.

---

## `GET /api/kyc/status/:referenceId`

**Response**

```json
{
  "referenceId": "uuid",
  "verificationStatus": "VERIFIED",
  "verificationTimestamp": "...",
  "signatureValid": true,
  "certificateTrusted": true,
  "documentFresh": true
}
```

---

## `GET /api/kyc/details/:referenceId`

When `VERIFIED`, returns permitted profile fields (no full Aadhaar, no Share Code, no raw XML).

```json
{
  "referenceId": "uuid",
  "verificationStatus": "VERIFIED",
  "name": "…",
  "gender": "M",
  "dateOfBirth": "…",
  "aadhaarLast4": "4321",
  "addressSummary": "…",
  "photographBase64": "…",
  "photoMimeHint": "image/jp2",
  "uidaiReferenceId": "…",
  "consentTimestamp": "...",
  "signatureValid": true,
  "certificateTrusted": true,
  "documentFresh": true
}
```

When not verified, returns the same shape as status (no PII fields).

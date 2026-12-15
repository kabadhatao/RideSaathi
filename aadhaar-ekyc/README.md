# Aadhaar Offline XML e-KYC Demo

Standalone **Node.js + Express + React + MongoDB** demo that verifies **UIDAI Aadhaar Paperless Offline e-KYC** ZIP files **without any paid third-party KYC API**.

Official download portal (for residents):  
https://myaadhaar.uidai.gov.in/offline-ekyc

> This repository originally hosts a Flutter RideSaathi app. This e-KYC demo lives in `aadhaar-ekyc/` as a clean standalone project.

## Features

- ZIP upload + 4-character Share Code + explicit consent
- Secure ZIP extract (`@zip.js/zip.js`) with ZIP Slip / bomb guards
- Offline XML parse (`OfflinePaperlessKyc`)
- **Real XML digital signature verification** via `xml-crypto`
- Trust only **pinned** certificates from `backend/certs` (never KeyInfo from the upload)
- Certificate validity + Offline `referenceId` freshness checks
- MongoDB persistence **without** Share Code / full Aadhaar / raw XML
- Helmet, rate limiting, API key auth
- React verification UI (intro → upload → progress → success/failure)
- Unit + integration tests with **synthetic** fixtures

## Prerequisites

- Node.js **20+**
- MongoDB running locally (or Atlas URI)
- OpenSSL CLI (for generating synthetic test certs)
- Official UIDAI Offline public key `.cer` files for real ZIP verification

## Quick start

### 1. Backend

```bash
cd aadhaar-ekyc/backend
cp .env.example .env
npm install
# Install official UIDAI cert(s) into ./certs — see docs/UIDAI_CERTIFICATES.md
npm run generate:fixtures   # optional: demo cert + synthetic ZIPs for tests

# If MongoDB is not installed locally, temporarily set in .env:
# USE_MEMORY_DB=1
# (MongoDB is required for production-like persistence.)

npm run dev
```

API: `http://localhost:4000`

### 2. Frontend

```bash
cd aadhaar-ekyc/frontend
cp .env.example .env
npm install
npm run dev
```

UI: `http://localhost:5173`

### 3. HTTPS (recommended)

Terminate TLS at a reverse proxy, **or** set in `backend/.env`:

```env
HTTPS_KEY_PATH=./certs/dev-key.pem
HTTPS_CERT_PATH=./certs/dev-cert.pem
```

## API documentation

See [`docs/API.md`](docs/API.md).

## UIDAI certificates

See [`docs/UIDAI_CERTIFICATES.md`](docs/UIDAI_CERTIFICATES.md).

Without a pinned trust store, the API **will not** return `VERIFIED`.

## Tests

```bash
cd aadhaar-ekyc/backend
npm run generate:fixtures
npm test
```

Coverage includes:

- Valid signed XML (synthetic demo cert)
- Invalid / unsigned XML
- Modified XML (tamper)
- Incorrect Share Code
- Untrusted signing certificate
- Expired / stale Offline document (`referenceId` age)
- XXE rejection
- Auth + consent validation

Synthetic fixtures are **not** genuine Aadhaar documents.

## Security notes

- Temporary uploads deleted after processing
- Size / entry limits on ZIP + XML
- XXE entity declarations rejected
- No logging of Share Code / Aadhaar / raw XML / photo
- API key required for KYC routes (replace with stronger auth for production)

## Project layout

```
aadhaar-ekyc/
  backend/          Express API, services, Mongo model, tests
  frontend/         React (Vite) verification UI
  docs/             API + UIDAI certificate instructions
```

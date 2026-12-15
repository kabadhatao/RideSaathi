# Configuring official UIDAI Offline e-KYC certificates

Signature verification **requires** independently pinned UIDAI public certificates.
Certificates embedded inside an uploaded ZIP/XML are **never** trusted.

## Where to get certificates

1. Open UIDAI **Data and Downloads**:  
   https://uidai.gov.in/en/data-and-download
2. Find **Offline e-KYC public key certificates** (Paperless Offline e-KYC).
3. Download the current file, for example:
   - `uidai_offline_publickey_2026.cer` (check UIDAI page for the latest name + expiry)

Historical Offline XMLs may need older UIDAI certs listed on the same page / Offline e-KYC documentation:
https://uidai.gov.in/en/aadhaar-paperless-offline-e-kyc

## Install into this project

```bash
# from aadhaar-ekyc/backend
mkdir -p certs
# copy the downloaded official file(s):
cp /path/to/uidai_offline_publickey_2026.cer ./certs/
```

Supported extensions: `.cer`, `.crt`, `.pem` (DER or PEM).

Set optional override:

```env
UIDAI_CERTS_DIR=./certs
```

Restart the backend. Logs should show `trust_store_loaded` with `count >= 1`.

## Trust rules enforced by this demo

1. Load certs only from `UIDAI_CERTS_DIR`.
2. For each candidate cert: check `notBefore` / `notAfter`.
3. Verify XMLDSIG with `xml-crypto` using `publicCert` from the trust store.
4. `getCertFromKeyInfo` is forced to `null` so KeyInfo inside the XML cannot supply the verifying key.
5. If the trust store is empty, verification **fails** and status stays `FAILED` (never `VERIFIED`).

## Demo / CI certificates

`npm run generate:fixtures` writes `certs/demo_trusted.pem` for **synthetic** tests only.
That certificate is **not** UIDAI. Do not use it to claim genuine Aadhaar verification.

For real Offline ZIPs from myAadhaar, you **must** install the official UIDAI Offline public key certificate(s).

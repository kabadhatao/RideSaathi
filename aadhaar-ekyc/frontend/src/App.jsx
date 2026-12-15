import { useMemo, useState } from 'react';
import axios from 'axios';
import './App.css';

const UIDAI_URL = 'https://myaadhaar.uidai.gov.in/offline-ekyc';
const API_BASE = import.meta.env.VITE_API_BASE || 'http://localhost:4000';
const API_KEY = import.meta.env.VITE_API_KEY || 'dev-api-key-change-me';

const STEPS = {
  INTRO: 'intro',
  UPLOAD: 'upload',
  LOADING: 'loading',
  SUCCESS: 'success',
  FAILURE: 'failure',
};

export default function App() {
  const [step, setStep] = useState(STEPS.INTRO);
  const [zipFile, setZipFile] = useState(null);
  const [shareCode, setShareCode] = useState('');
  const [consent, setConsent] = useState(false);
  const [progress, setProgress] = useState(0);
  const [error, setError] = useState('');
  const [result, setResult] = useState(null);
  const [details, setDetails] = useState(null);

  const canSubmit = useMemo(
    () => Boolean(zipFile && /^[A-Za-z0-9]{4}$/.test(shareCode) && consent),
    [zipFile, shareCode, consent],
  );

  async function onVerify(e) {
    e.preventDefault();
    if (!canSubmit) return;
    setError('');
    setStep(STEPS.LOADING);
    setProgress(8);

    try {
      const form = new FormData();
      form.append('zipFile', zipFile);
      form.append('shareCode', shareCode);
      form.append('consent', 'true');

      const uploadRes = await axios.post(
        `${API_BASE}/api/kyc/offline-xml/upload`,
        form,
        {
          headers: { 'X-API-Key': API_KEY },
          onUploadProgress: (evt) => {
            if (!evt.total) return;
            setProgress(Math.min(70, Math.round((evt.loaded / evt.total) * 70)));
          },
          validateStatus: () => true,
        },
      );

      setProgress(85);
      const body = uploadRes.data;
      setResult(body);

      if (body.verificationStatus === 'VERIFIED' && body.referenceId) {
        const det = await axios.get(
          `${API_BASE}/api/kyc/details/${body.referenceId}`,
          { headers: { 'X-API-Key': API_KEY } },
        );
        setDetails(det.data);
        setProgress(100);
        setStep(STEPS.SUCCESS);
      } else {
        setProgress(100);
        setStep(STEPS.FAILURE);
      }
    } catch (err) {
      setError(err?.response?.data?.message || err.message || 'Upload failed');
      setStep(STEPS.FAILURE);
    }
  }

  function reset() {
    setZipFile(null);
    setShareCode('');
    setConsent(false);
    setProgress(0);
    setError('');
    setResult(null);
    setDetails(null);
    setStep(STEPS.UPLOAD);
  }

  return (
    <div className="page">
      <header className="hero">
        <p className="eyebrow">RideSaathi · Demo</p>
        <h1>Aadhaar Offline XML e-KYC</h1>
        <p className="lede">
          Zero paid KYC APIs. Verify UIDAI Offline e-KYC ZIP locally with Share
          Code, consent, and cryptographic signature checks against pinned
          UIDAI trust certificates.
        </p>
      </header>

      <main className="card">
        {step === STEPS.INTRO && (
          <section>
            <h2>How Offline e-KYC works</h2>
            <ol className="steps">
              <li>
                Download your Offline e-KYC ZIP from the official UIDAI portal.
              </li>
              <li>Remember the 4-character Share Code you set during download.</li>
              <li>Upload the ZIP here, enter the Share Code, and give consent.</li>
              <li>
                Our Node.js backend decrypts the ZIP, parses XML, and verifies
                the UIDAI digital signature — without storing Share Code or full
                Aadhaar.
              </li>
            </ol>
            <a
              className="link-btn"
              href={UIDAI_URL}
              target="_blank"
              rel="noreferrer"
            >
              Open official UIDAI Offline e-KYC download
            </a>
            <div className="hint">
              Portal: <code>{UIDAI_URL}</code>
            </div>
            <button type="button" className="primary" onClick={() => setStep(STEPS.UPLOAD)}>
              Continue to verification
            </button>
          </section>
        )}

        {step === STEPS.UPLOAD && (
          <form onSubmit={onVerify}>
            <h2>Upload & verify</h2>
            <label className="field">
              <span>Aadhaar Offline XML ZIP</span>
              <input
                type="file"
                accept=".zip,application/zip"
                onChange={(e) => setZipFile(e.target.files?.[0] || null)}
              />
            </label>
            <label className="field">
              <span>4-character Share Code</span>
              <input
                type="password"
                inputMode="numeric"
                maxLength={4}
                autoComplete="one-time-code"
                value={shareCode}
                onChange={(e) =>
                  setShareCode(e.target.value.replace(/[^A-Za-z0-9]/g, '').slice(0, 4))
                }
                placeholder="••••"
              />
            </label>
            <label className="consent">
              <input
                type="checkbox"
                checked={consent}
                onChange={(e) => setConsent(e.target.checked)}
              />
              <span>
                I confirm I am the Aadhaar holder (or authorised), I downloaded
                this Offline e-KYC myself from UIDAI, and I consent to RideSaathi
                processing it solely for identity verification. Share Code and
                raw XML will not be stored.
              </span>
            </label>
            <button type="submit" className="primary" disabled={!canSubmit}>
              Verify Offline e-KYC
            </button>
            <button type="button" className="ghost" onClick={() => setStep(STEPS.INTRO)}>
              Back
            </button>
          </form>
        )}

        {step === STEPS.LOADING && (
          <section className="loading">
            <h2>Verifying…</h2>
            <p>Decrypting ZIP · parsing XML · validating UIDAI signature</p>
            <div className="bar">
              <div className="bar-fill" style={{ width: `${progress}%` }} />
            </div>
            <p className="hint">{progress}% </p>
          </section>
        )}

        {step === STEPS.SUCCESS && details && (
          <section className="success">
            <h2>Verified</h2>
            <p className="badge ok">Signature + trust + freshness checks passed</p>
            <div className="profile">
              <Photo details={details} />
              <div>
                <h3>{details.name}</h3>
                <dl>
                  <div><dt>Gender</dt><dd>{details.gender || '—'}</dd></div>
                  <div><dt>DOB / YoB</dt><dd>{details.dateOfBirth || '—'}</dd></div>
                  <div><dt>Aadhaar (last 4)</dt><dd>{details.aadhaarLast4 || '—'}</dd></div>
                  <div><dt>Address</dt><dd>{details.addressSummary || '—'}</dd></div>
                  <div><dt>Reference</dt><dd className="mono">{details.referenceId}</dd></div>
                </dl>
              </div>
            </div>
            <button type="button" className="primary" onClick={reset}>
              Verify another file
            </button>
          </section>
        )}

        {step === STEPS.FAILURE && (
          <section className="failure">
            <h2>Verification failed</h2>
            <p className="badge bad">
              {result?.failureReason || error || 'Could not verify Offline e-KYC'}
            </p>
            <p className="hint">
              Common causes: wrong Share Code, modified XML, untrusted/missing
              UIDAI certificate on server, or stale Offline download.
            </p>
            {result?.referenceId && (
              <p className="mono">Ref: {result.referenceId}</p>
            )}
            <button type="button" className="primary" onClick={reset}>
              Try again
            </button>
          </section>
        )}
      </main>

      <footer className="footer">
        Demo only · Configure official UIDAI certs in <code>backend/certs</code> ·
        No paid third-party KYC API
      </footer>
    </div>
  );
}

function Photo({ details }) {
  if (!details.photographBase64) {
    return <div className="photo placeholder">No photo</div>;
  }
  const mime = details.photoMimeHint || 'image/jp2';
  const src = `data:${mime};base64,${details.photographBase64}`;
  return (
    <img
      className="photo"
      src={src}
      alt="e-KYC photograph"
      onError={(e) => {
        e.currentTarget.replaceWith(
          Object.assign(document.createElement('div'), {
            className: 'photo placeholder',
            textContent: 'Photo (JP2) — preview unsupported in this browser',
          }),
        );
      }}
    />
  );
}

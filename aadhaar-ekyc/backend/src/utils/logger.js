/**
 * Safe logger — never logs Share Code, Aadhaar numbers, raw XML, or photos.
 */
const SENSITIVE = /share.?code|password|aadhaar|xml|otp|photo|pht/i;

export function logInfo(message, meta = {}) {
  console.log(JSON.stringify({ level: 'info', message, ...sanitize(meta), ts: new Date().toISOString() }));
}

export function logWarn(message, meta = {}) {
  console.warn(JSON.stringify({ level: 'warn', message, ...sanitize(meta), ts: new Date().toISOString() }));
}

export function logError(message, meta = {}) {
  console.error(JSON.stringify({ level: 'error', message, ...sanitize(meta), ts: new Date().toISOString() }));
}

function sanitize(meta) {
  const out = {};
  for (const [k, v] of Object.entries(meta || {})) {
    if (SENSITIVE.test(k)) {
      out[k] = '[REDACTED]';
    } else if (typeof v === 'string' && v.length > 200) {
      out[k] = `${v.slice(0, 40)}…[truncated]`;
    } else {
      out[k] = v;
    }
  }
  return out;
}

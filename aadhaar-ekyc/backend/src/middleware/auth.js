import { config } from '../config.js';

/**
 * Simple API-key auth for demo / agency backend protection.
 * Production: replace with OAuth2 / session auth as needed.
 */
export function requireApiKey(req, res, next) {
  const header = req.get('x-api-key') || req.get('authorization') || '';
  const token = header.toLowerCase().startsWith('bearer ')
    ? header.slice(7).trim()
    : header.trim();

  if (!token || token !== config.apiKey) {
    return res.status(401).json({
      error: 'Unauthorized',
      message: 'Valid API key required (X-API-Key or Authorization: Bearer).',
    });
  }
  return next();
}

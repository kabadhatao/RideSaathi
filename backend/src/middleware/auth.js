import jwt from 'jsonwebtoken';

import { config } from '../config.js';
import { query } from '../db.js';
import { forbidden, unauthorized } from '../utils/httpError.js';

export function signToken(user) {
  return jwt.sign({ sub: user.id, role: user.role }, config.jwtSecret, {
    expiresIn: config.jwtExpiresIn,
  });
}

/** Requires a valid `Authorization: Bearer <token>` header. */
export async function requireAuth(req, _res, next) {
  try {
    const header = req.headers.authorization ?? '';
    const [scheme, token] = header.split(' ');
    if (scheme !== 'Bearer' || !token) throw unauthorized();

    let payload;
    try {
      payload = jwt.verify(token, config.jwtSecret);
    } catch {
      throw unauthorized('Invalid or expired token');
    }

    const { rows } = await query(
      'SELECT id, name, phone, email, role FROM users WHERE id = $1',
      [payload.sub],
    );
    if (rows.length === 0) throw unauthorized('User no longer exists');

    req.user = rows[0];
    next();
  } catch (err) {
    next(err);
  }
}

export function requireAdmin(req, _res, next) {
  if (req.user?.role !== 'admin') return next(forbidden('Admin only'));
  next();
}

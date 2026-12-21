import bcrypt from 'bcryptjs';
import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { requireAuth, signToken } from '../middleware/auth.js';
import { mapUser } from '../mappers.js';
import { conflict, unauthorized } from '../utils/httpError.js';
import { asyncHandler, parse } from '../utils/validate.js';

const router = Router();

const phone = z
  .string()
  .trim()
  .regex(/^\+?[0-9]{10,13}$/, 'Enter a valid phone number');

const registerSchema = z.object({
  name: z.string().trim().min(2).max(80),
  phone,
  email: z.email().optional(),
  password: z.string().min(6).max(72),
});

const loginSchema = z.object({
  phone,
  password: z.string().min(1),
});

router.post(
  '/register',
  asyncHandler(async (req, res) => {
    const body = parse(registerSchema, req.body);

    const dup = await query(
      'SELECT 1 FROM users WHERE phone = $1 OR ($2::text IS NOT NULL AND email = $2)',
      [body.phone, body.email ?? null],
    );
    if (dup.rowCount > 0) throw conflict('Phone or email already registered');

    const hash = await bcrypt.hash(body.password, 10);
    const { rows } = await query(
      `INSERT INTO users (name, phone, email, password_hash)
       VALUES ($1, $2, $3, $4) RETURNING *`,
      [body.name, body.phone, body.email ?? null, hash],
    );
    const user = rows[0];
    res.status(201).json({ token: signToken(user), user: mapUser(user) });
  }),
);

router.post(
  '/login',
  asyncHandler(async (req, res) => {
    const body = parse(loginSchema, req.body);
    const { rows } = await query('SELECT * FROM users WHERE phone = $1', [
      body.phone,
    ]);
    const user = rows[0];
    const ok = user && (await bcrypt.compare(body.password, user.password_hash));
    if (!ok) throw unauthorized('Invalid phone or password');
    res.json({ token: signToken(user), user: mapUser(user) });
  }),
);

router.get(
  '/me',
  requireAuth,
  asyncHandler(async (req, res) => {
    const { rows } = await query('SELECT * FROM users WHERE id = $1', [
      req.user.id,
    ]);
    res.json({ user: mapUser(rows[0]) });
  }),
);

export default router;

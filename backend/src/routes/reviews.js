import { Router } from 'express';
import { z } from 'zod';

import { query, withTransaction } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { mapReview } from '../mappers.js';
import { badRequest, forbidden, notFound } from '../utils/httpError.js';
import { asyncHandler, parse, uuidParam } from '../utils/validate.js';

const router = Router();

const createSchema = z.object({
  bookingId: z.uuid(),
  rating: z.number().int().min(1).max(5),
  comment: z.string().trim().max(500).default(''),
});

/** Passenger reviews driver, or driver reviews passenger, after completion. */
router.post(
  '/',
  requireAuth,
  asyncHandler(async (req, res) => {
    const b = parse(createSchema, req.body);

    const review = await withTransaction(async (client) => {
      const { rows } = await client.query(
        `SELECT b.passenger_id, b.status, r.driver_id
           FROM bookings b JOIN rides r ON r.id = b.ride_id
          WHERE b.id = $1`,
        [b.bookingId],
      );
      const booking = rows[0];
      if (!booking) throw notFound('Booking not found');
      if (booking.status !== 'completed') {
        throw badRequest('You can only review completed trips');
      }

      let targetId;
      if (req.user.id === booking.passenger_id) targetId = booking.driver_id;
      else if (req.user.id === booking.driver_id) targetId = booking.passenger_id;
      else throw forbidden();

      const inserted = await client.query(
        `INSERT INTO reviews (booking_id, author_id, target_id, rating, comment)
         VALUES ($1,$2,$3,$4,$5) RETURNING *`,
        [b.bookingId, req.user.id, targetId, b.rating, b.comment],
      );

      await client.query(
        `UPDATE users
            SET rating = (SELECT ROUND(AVG(rating)::numeric, 1)
                            FROM reviews WHERE target_id = $1)
          WHERE id = $1`,
        [targetId],
      );
      return inserted.rows[0];
    });

    res.status(201).json({ review: mapReview({ ...review, author_name: req.user.name }) });
  }),
);

router.get(
  '/user/:id',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { rows } = await query(
      `SELECT rv.*, u.name AS author_name
         FROM reviews rv JOIN users u ON u.id = rv.author_id
        WHERE rv.target_id = $1
        ORDER BY rv.created_at DESC
        LIMIT 50`,
      [id],
    );
    res.json({ reviews: rows.map(mapReview) });
  }),
);

export default router;

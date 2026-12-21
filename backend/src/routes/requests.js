import { Router } from 'express';
import { z } from 'zod';

import { query, withTransaction } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { mapRequest } from '../mappers.js';
import { createBookingTx } from '../services/bookingService.js';
import { badRequest, conflict, forbidden, notFound } from '../utils/httpError.js';
import { asyncHandler, parse, uuidParam } from '../utils/validate.js';

const router = Router();
router.use(requireAuth);

const REQUEST_SELECT = `
  SELECT q.*, p.name AS passenger_name, d.name AS accepted_driver_name,
         b.pickup_pin AS accepted_pickup_pin
    FROM ride_requests q
    JOIN users p ON p.id = q.passenger_id
    LEFT JOIN users d ON d.id = q.accepted_driver_id
    LEFT JOIN bookings b ON b.id = q.accepted_booking_id`;

const createSchema = z.object({
  fromCity: z.string().trim().min(2),
  toCity: z.string().trim().min(2),
  date: z.iso.date(),
  timeWindow: z.string().trim().default(''),
  seats: z.number().int().min(1).max(8).default(1),
  vehiclePref: z.enum(['any', 'car', 'bike']).default('any'),
  maxBudget: z.number().int().min(0).optional(),
  note: z.string().trim().max(500).default(''),
});

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const b = parse(createSchema, req.body);
    const { rows } = await query(
      `INSERT INTO ride_requests
         (passenger_id, from_city, to_city, travel_date, time_window, seats,
          vehicle_pref, max_budget, note)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING id`,
      [
        req.user.id, b.fromCity, b.toCity, b.date, b.timeWindow, b.seats,
        b.vehiclePref, b.maxBudget ?? null, b.note,
      ],
    );
    const full = await query(`${REQUEST_SELECT} WHERE q.id = $1`, [rows[0].id]);
    res.status(201).json({ request: mapRequest(full.rows[0]) });
  }),
);

/** Open passenger requests that drivers can accept (excludes my own). */
router.get(
  '/open',
  asyncHandler(async (req, res) => {
    const from = req.query.from ? `%${req.query.from}%` : '%';
    const to = req.query.to ? `%${req.query.to}%` : '%';
    const { rows } = await query(
      `${REQUEST_SELECT}
        WHERE q.status = 'open' AND q.passenger_id <> $1
          AND q.travel_date >= CURRENT_DATE
          AND q.from_city ILIKE $2 AND q.to_city ILIKE $3
        ORDER BY q.travel_date ASC, q.created_at DESC
        LIMIT 100`,
      [req.user.id, from, to],
    );
    // Never leak a PIN on the public list.
    res.json({
      requests: rows.map((r) => ({ ...mapRequest(r), acceptedPickupPin: null })),
    });
  }),
);

router.get(
  '/mine',
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `${REQUEST_SELECT} WHERE q.passenger_id = $1 ORDER BY q.created_at DESC`,
      [req.user.id],
    );
    res.json({ requests: rows.map(mapRequest) });
  }),
);

const acceptSchema = z.object({ rideId: z.uuid() });

/**
 * A driver accepts an open request using one of their own rides.
 * Creates a confirmed booking for the passenger (with a pickup PIN) and
 * links it back to the request.
 */
router.post(
  '/:id/accept',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { rideId } = parse(acceptSchema, req.body);

    await withTransaction(async (client) => {
      const { rows } = await client.query(
        'SELECT * FROM ride_requests WHERE id = $1 FOR UPDATE',
        [id],
      );
      const request = rows[0];
      if (!request) throw notFound('Request not found');
      if (request.status !== 'open') {
        throw conflict(`Request is already ${request.status}`);
      }
      if (request.passenger_id === req.user.id) {
        throw badRequest('You cannot accept your own request');
      }

      const rideRes = await client.query('SELECT driver_id FROM rides WHERE id = $1', [
        rideId,
      ]);
      if (!rideRes.rows[0]) throw notFound('Ride not found');
      if (rideRes.rows[0].driver_id !== req.user.id) throw forbidden();

      const booking = await createBookingTx(client, {
        rideId,
        passengerId: request.passenger_id,
        seats: request.seats,
      });
      // Driver explicitly accepted, so the passenger is confirmed.
      await client.query(
        `UPDATE bookings SET status = 'confirmed', updated_at = now() WHERE id = $1`,
        [booking.id],
      );
      await client.query(
        `UPDATE ride_requests
            SET status = 'accepted', accepted_ride_id = $2,
                accepted_booking_id = $3, accepted_driver_id = $4
          WHERE id = $1`,
        [id, rideId, booking.id, req.user.id],
      );
    });

    const { rows } = await query(`${REQUEST_SELECT} WHERE q.id = $1`, [id]);
    res.json({ request: { ...mapRequest(rows[0]), acceptedPickupPin: null } });
  }),
);

router.post(
  '/:id/cancel',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { rows } = await query(
      `UPDATE ride_requests SET status = 'cancelled'
        WHERE id = $1 AND passenger_id = $2 AND status = 'open'
        RETURNING id`,
      [id, req.user.id],
    );
    if (!rows[0]) {
      throw notFound('Open request not found (only your open requests can be cancelled)');
    }
    const full = await query(`${REQUEST_SELECT} WHERE q.id = $1`, [id]);
    res.json({ request: mapRequest(full.rows[0]) });
  }),
);

export default router;

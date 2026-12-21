import { Router } from 'express';
import { z } from 'zod';

import { query, withTransaction } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { mapRide } from '../mappers.js';
import { badRequest, forbidden, notFound } from '../utils/httpError.js';
import { asyncHandler, parse, uuidParam } from '../utils/validate.js';

const router = Router();

const RIDE_SELECT = `
  SELECT r.*,
         u.name AS driver_name, u.rating AS driver_rating,
         u.trips_completed AS driver_trips, u.is_verified AS driver_verified
    FROM rides r
    JOIN users u ON u.id = r.driver_id`;

const bool = z
  .enum(['true', 'false', '1', '0'])
  .transform((v) => v === 'true' || v === '1');

const searchSchema = z.object({
  from: z.string().trim().optional(),
  to: z.string().trim().optional(),
  date: z.iso.date().optional(),
  seats: z.coerce.number().int().min(1).optional(),
  vehicleType: z.enum(['car', 'bike']).optional(),
  womenOnly: bool.optional(),
  instantBook: bool.optional(),
  maxPrice: z.coerce.number().int().min(0).optional(),
  sort: z.enum(['time', 'price', 'rating']).default('time'),
  limit: z.coerce.number().int().min(1).max(100).default(30),
  offset: z.coerce.number().int().min(0).default(0),
});

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const f = parse(searchSchema, req.query);
    const where = [
      `r.status = 'scheduled'`,
      'r.seats_available > 0',
      'r.departure_time > now()',
    ];
    const params = [];
    const add = (sql, value) => {
      params.push(value);
      where.push(sql.replace('?', `$${params.length}`));
    };

    if (f.from) add('r.from_city ILIKE ?', `%${f.from}%`);
    if (f.to) add('r.to_city ILIKE ?', `%${f.to}%`);
    if (f.date) add('r.departure_time::date = ?::date', f.date);
    if (f.seats) add('r.seats_available >= ?', f.seats);
    if (f.vehicleType) add('r.vehicle_type = ?', f.vehicleType);
    if (f.womenOnly !== undefined) add('r.women_only = ?', f.womenOnly);
    if (f.instantBook !== undefined) add('r.instant_book = ?', f.instantBook);
    if (f.maxPrice !== undefined) add('r.price_inr <= ?', f.maxPrice);

    const order = {
      time: 'r.departure_time ASC',
      price: 'r.price_inr ASC, r.departure_time ASC',
      rating: 'u.rating DESC, r.departure_time ASC',
    }[f.sort];

    params.push(f.limit, f.offset);
    const { rows } = await query(
      `${RIDE_SELECT}
        WHERE ${where.join(' AND ')}
        ORDER BY ${order}
        LIMIT $${params.length - 1} OFFSET $${params.length}`,
      params,
    );
    res.json({ rides: rows.map(mapRide) });
  }),
);

router.get(
  '/mine',
  requireAuth,
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `${RIDE_SELECT} WHERE r.driver_id = $1 ORDER BY r.departure_time DESC`,
      [req.user.id],
    );
    res.json({ rides: rows.map(mapRide) });
  }),
);

router.get(
  '/:id',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { rows } = await query(`${RIDE_SELECT} WHERE r.id = $1`, [id]);
    if (!rows[0]) throw notFound('Ride not found');
    res.json({ ride: mapRide(rows[0]) });
  }),
);

const createSchema = z
  .object({
    fromCity: z.string().trim().min(2),
    toCity: z.string().trim().min(2),
    fromPoint: z.string().trim().default(''),
    toPoint: z.string().trim().default(''),
    departureTime: z.iso.datetime({ offset: true }),
    priceInr: z.number().int().min(0),
    seatsTotal: z.number().int().min(1).max(8),
    vehicleType: z.enum(['car', 'bike']).default('car'),
    carModel: z.string().trim().default(''),
    carColor: z.string().trim().default(''),
    plateNumber: z.string().trim().toUpperCase().default(''),
    helmetProvided: z.boolean().default(false),
    vibeTags: z.array(z.string().trim().min(1)).max(10).default([]),
    womenOnly: z.boolean().default(false),
    instantBook: z.boolean().default(false),
    distanceKm: z.number().min(0).default(0),
    durationLabel: z.string().trim().default(''),
    driverNote: z.string().trim().max(500).default(''),
  })
  .refine((v) => new Date(v.departureTime) > new Date(), {
    path: ['departureTime'],
    message: 'Departure must be in the future',
  });

router.post(
  '/',
  requireAuth,
  asyncHandler(async (req, res) => {
    const b = parse(createSchema, req.body);
    const { rows } = await query(
      `INSERT INTO rides (
         driver_id, from_city, to_city, from_point, to_point, departure_time,
         price_inr, seats_total, seats_available, vehicle_type, car_model,
         car_color, plate_number, helmet_provided, vibe_tags, women_only,
         instant_book, distance_km, duration_label, driver_note)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19)
       RETURNING id`,
      [
        req.user.id, b.fromCity, b.toCity, b.fromPoint, b.toPoint,
        b.departureTime, b.priceInr, b.seatsTotal, b.vehicleType, b.carModel,
        b.carColor, b.plateNumber, b.helmetProvided, b.vibeTags, b.womenOnly,
        b.instantBook, b.distanceKm, b.durationLabel, b.driverNote,
      ],
    );
    const full = await query(`${RIDE_SELECT} WHERE r.id = $1`, [rows[0].id]);
    res.status(201).json({ ride: mapRide(full.rows[0]) });
  }),
);

const statusSchema = z.object({
  status: z.enum(['live', 'completed', 'cancelled']),
});

/**
 * Driver lifecycle: scheduled -> live -> completed, or cancelled.
 * Completing a ride also completes its bookings and linked passenger requests.
 */
router.patch(
  '/:id/status',
  requireAuth,
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { status } = parse(statusSchema, req.body);

    await withTransaction(async (client) => {
      const { rows } = await client.query(
        'SELECT * FROM rides WHERE id = $1 FOR UPDATE',
        [id],
      );
      const ride = rows[0];
      if (!ride) throw notFound('Ride not found');
      if (ride.driver_id !== req.user.id) throw forbidden();

      const allowed = {
        scheduled: ['live', 'cancelled'],
        live: ['completed'],
      }[ride.status];
      if (!allowed?.includes(status)) {
        throw badRequest(`Cannot change ride from ${ride.status} to ${status}`);
      }

      await client.query('UPDATE rides SET status = $2 WHERE id = $1', [
        id,
        status,
      ]);

      if (status === 'cancelled') {
        await client.query(
          `UPDATE ride_requests SET status = 'open', accepted_ride_id = NULL,
                  accepted_booking_id = NULL, accepted_driver_id = NULL
            WHERE accepted_ride_id = $1 AND status = 'accepted'`,
          [id],
        );
        await client.query(
          `UPDATE bookings
              SET status = 'cancelled', cancellation_reason = 'Driver cancelled the ride',
                  updated_at = now()
            WHERE ride_id = $1 AND status IN ('pending', 'confirmed')`,
          [id],
        );
      }

      if (status === 'live') {
        await client.query(
          `UPDATE bookings SET status = 'in_progress', updated_at = now()
            WHERE ride_id = $1 AND status = 'confirmed'`,
          [id],
        );
      }

      if (status === 'completed') {
        await client.query(
          `UPDATE bookings SET status = 'completed', updated_at = now()
            WHERE ride_id = $1 AND status IN ('confirmed', 'in_progress')`,
          [id],
        );
        await client.query(
          `UPDATE ride_requests SET status = 'completed'
            WHERE accepted_ride_id = $1 AND status = 'accepted'`,
          [id],
        );
        await client.query(
          'UPDATE users SET trips_completed = trips_completed + 1 WHERE id = $1',
          [ride.driver_id],
        );
        await client.query(
          `UPDATE users SET trips_completed = trips_completed + 1
            WHERE id IN (SELECT passenger_id FROM bookings
                          WHERE ride_id = $1 AND status = 'completed')`,
          [id],
        );
      }
    });

    const { rows } = await query(`${RIDE_SELECT} WHERE r.id = $1`, [id]);
    res.json({ ride: mapRide(rows[0]) });
  }),
);

export default router;

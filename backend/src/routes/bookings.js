import { Router } from 'express';
import { z } from 'zod';

import { query, withTransaction } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { mapBooking } from '../mappers.js';
import { cancelBookingTx, createBookingTx } from '../services/bookingService.js';
import { badRequest, forbidden, notFound } from '../utils/httpError.js';
import { asyncHandler, parse, uuidParam } from '../utils/validate.js';

const router = Router();
router.use(requireAuth);

const BOOKING_SELECT = `
  SELECT b.*, p.name AS passenger_name,
         r.driver_id, d.name AS driver_name, r.from_city, r.to_city,
         r.departure_time, r.vehicle_type, r.car_model, r.plate_number,
         r.status AS ride_status
    FROM bookings b
    JOIN rides r ON r.id = b.ride_id
    JOIN users d ON d.id = r.driver_id
    JOIN users p ON p.id = b.passenger_id`;

const createSchema = z.object({
  rideId: z.uuid(),
  seats: z.number().int().min(1).max(8).default(1),
});

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const { rideId, seats } = parse(createSchema, req.body);
    const booking = await withTransaction((client) =>
      createBookingTx(client, { rideId, passengerId: req.user.id, seats }),
    );
    const { rows } = await query(`${BOOKING_SELECT} WHERE b.id = $1`, [
      booking.id,
    ]);
    res.status(201).json({ booking: mapBooking(rows[0]) });
  }),
);

/** Bookings where I'm the passenger. */
router.get(
  '/mine',
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `${BOOKING_SELECT} WHERE b.passenger_id = $1 ORDER BY b.created_at DESC`,
      [req.user.id],
    );
    res.json({ bookings: rows.map(mapBooking) });
  }),
);

/** Bookings on rides I drive (pickup PIN is hidden from the driver). */
router.get(
  '/as-driver',
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `${BOOKING_SELECT} WHERE r.driver_id = $1 ORDER BY b.created_at DESC`,
      [req.user.id],
    );
    res.json({
      bookings: rows.map((r) => ({ ...mapBooking(r), pickupPin: undefined })),
    });
  }),
);

router.get(
  '/:id',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { rows } = await query(`${BOOKING_SELECT} WHERE b.id = $1`, [id]);
    const row = rows[0];
    if (!row) throw notFound('Booking not found');
    if (row.passenger_id !== req.user.id && row.driver_id !== req.user.id) {
      throw forbidden();
    }
    const booking = mapBooking(row);
    if (row.driver_id === req.user.id) booking.pickupPin = undefined;
    res.json({ booking });
  }),
);

const cancelSchema = z.object({
  reason: z.string().trim().min(2).max(300).optional(),
});

router.post(
  '/:id/cancel',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { reason } = parse(cancelSchema, req.body ?? {});
    await withTransaction((client) =>
      cancelBookingTx(client, { bookingId: id, userId: req.user.id, reason }),
    );
    const { rows } = await query(`${BOOKING_SELECT} WHERE b.id = $1`, [id]);
    res.json({ booking: mapBooking(rows[0]) });
  }),
);

const pinSchema = z.object({ pin: z.string().regex(/^[0-9]{4}$/) });

/**
 * Driver confirms the passenger's pickup PIN.
 * pending/confirmed -> in_progress, and the ride goes LIVE.
 */
router.post(
  '/:id/verify-pin',
  asyncHandler(async (req, res) => {
    const { id } = parse(uuidParam, req.params);
    const { pin } = parse(pinSchema, req.body);

    await withTransaction(async (client) => {
      const { rows } = await client.query(
        `SELECT b.*, r.driver_id, r.status AS ride_status
           FROM bookings b JOIN rides r ON r.id = b.ride_id
          WHERE b.id = $1 FOR UPDATE OF b`,
        [id],
      );
      const b = rows[0];
      if (!b) throw notFound('Booking not found');
      if (b.driver_id !== req.user.id) throw forbidden();
      if (!['pending', 'confirmed'].includes(b.status)) {
        throw badRequest(`Booking is ${b.status}`);
      }
      if (b.pickup_pin !== pin) throw badRequest('Incorrect PIN');

      await client.query(
        `UPDATE bookings SET status = 'in_progress', updated_at = now() WHERE id = $1`,
        [id],
      );
      if (b.ride_status === 'scheduled') {
        await client.query(`UPDATE rides SET status = 'live' WHERE id = $1`, [
          b.ride_id,
        ]);
      }
    });

    const { rows } = await query(`${BOOKING_SELECT} WHERE b.id = $1`, [id]);
    const booking = mapBooking(rows[0]);
    booking.pickupPin = undefined;
    res.json({ booking });
  }),
);

export default router;

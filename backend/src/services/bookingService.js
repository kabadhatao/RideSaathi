import { randomInt } from 'node:crypto';

import { badRequest, conflict, forbidden, notFound } from '../utils/httpError.js';

const generatePin = () => String(randomInt(0, 10_000)).padStart(4, '0');

/**
 * Create a booking inside an existing transaction.
 * Locks the ride row so concurrent bookings can never oversell seats.
 */
export async function createBookingTx(client, { rideId, passengerId, seats }) {
  const rideRes = await client.query(
    'SELECT * FROM rides WHERE id = $1 FOR UPDATE',
    [rideId],
  );
  const ride = rideRes.rows[0];
  if (!ride) throw notFound('Ride not found');
  if (ride.status !== 'scheduled') {
    throw badRequest('This ride is no longer open for booking');
  }
  if (ride.driver_id === passengerId) {
    throw badRequest('You cannot book your own ride');
  }
  if (new Date(ride.departure_time) < new Date()) {
    throw badRequest('This ride has already departed');
  }
  if (ride.seats_available < seats) {
    throw conflict(`Only ${ride.seats_available} seat(s) left on this ride`);
  }

  const existing = await client.query(
    `SELECT 1 FROM bookings
      WHERE ride_id = $1 AND passenger_id = $2
        AND status IN ('pending', 'confirmed', 'in_progress')`,
    [rideId, passengerId],
  );
  if (existing.rowCount > 0) {
    throw conflict('You already have an active booking on this ride');
  }

  await client.query(
    'UPDATE rides SET seats_available = seats_available - $2 WHERE id = $1',
    [rideId, seats],
  );

  const status = ride.instant_book ? 'confirmed' : 'pending';
  const { rows } = await client.query(
    `INSERT INTO bookings (ride_id, passenger_id, seats, total_inr, pickup_pin, status)
     VALUES ($1, $2, $3, $4, $5, $6)
     RETURNING *`,
    [rideId, passengerId, seats, ride.price_inr * seats, generatePin(), status],
  );
  return rows[0];
}

/**
 * Cancel a booking inside a transaction and release its seats.
 * Allowed for the passenger or the ride's driver, until the trip is LIVE.
 */
export async function cancelBookingTx(client, { bookingId, userId, reason }) {
  const { rows } = await client.query(
    `SELECT b.*, r.driver_id
       FROM bookings b JOIN rides r ON r.id = b.ride_id
      WHERE b.id = $1
      FOR UPDATE OF b`,
    [bookingId],
  );
  const booking = rows[0];
  if (!booking) throw notFound('Booking not found');
  if (booking.passenger_id !== userId && booking.driver_id !== userId) {
    throw forbidden();
  }
  if (!['pending', 'confirmed'].includes(booking.status)) {
    throw badRequest(
      booking.status === 'in_progress'
        ? 'Trip is already live — it can no longer be cancelled'
        : `Booking is already ${booking.status}`,
    );
  }

  await client.query(
    'UPDATE rides SET seats_available = LEAST(seats_total, seats_available + $2) WHERE id = $1',
    [booking.ride_id, booking.seats],
  );
  const updated = await client.query(
    `UPDATE bookings
        SET status = 'cancelled', cancellation_reason = $2, updated_at = now()
      WHERE id = $1
      RETURNING *`,
    [bookingId, reason ?? null],
  );
  // Re-open any passenger request that was fulfilled by this booking.
  await client.query(
    `UPDATE ride_requests
        SET status = 'open', accepted_ride_id = NULL,
            accepted_booking_id = NULL, accepted_driver_id = NULL
      WHERE accepted_booking_id = $1 AND status = 'accepted'`,
    [bookingId],
  );
  return updated.rows[0];
}

-- RideSaathi PostgreSQL schema (idempotent: safe to run multiple times)

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS users (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name            TEXT        NOT NULL,
  phone           TEXT        NOT NULL UNIQUE,
  email           TEXT        UNIQUE,
  password_hash   TEXT        NOT NULL,
  role            TEXT        NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  rating          NUMERIC(2,1) NOT NULL DEFAULT 5.0,
  trips_completed INTEGER     NOT NULL DEFAULT 0,
  is_verified     BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS rides (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id       UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  from_city       TEXT        NOT NULL,
  to_city         TEXT        NOT NULL,
  from_point      TEXT        NOT NULL DEFAULT '',
  to_point        TEXT        NOT NULL DEFAULT '',
  departure_time  TIMESTAMPTZ NOT NULL,
  price_inr       INTEGER     NOT NULL CHECK (price_inr >= 0),
  seats_total     INTEGER     NOT NULL CHECK (seats_total > 0),
  seats_available INTEGER     NOT NULL CHECK (seats_available >= 0),
  vehicle_type    TEXT        NOT NULL DEFAULT 'car' CHECK (vehicle_type IN ('car', 'bike')),
  car_model       TEXT        NOT NULL DEFAULT '',
  car_color       TEXT        NOT NULL DEFAULT '',
  plate_number    TEXT        NOT NULL DEFAULT '',
  helmet_provided BOOLEAN     NOT NULL DEFAULT FALSE,
  vibe_tags       TEXT[]      NOT NULL DEFAULT '{}',
  women_only      BOOLEAN     NOT NULL DEFAULT FALSE,
  instant_book    BOOLEAN     NOT NULL DEFAULT FALSE,
  distance_km     NUMERIC(7,1) NOT NULL DEFAULT 0,
  duration_label  TEXT        NOT NULL DEFAULT '',
  driver_note     TEXT        NOT NULL DEFAULT '',
  status          TEXT        NOT NULL DEFAULT 'scheduled'
                  CHECK (status IN ('scheduled', 'live', 'completed', 'cancelled')),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (seats_available <= seats_total)
);

CREATE INDEX IF NOT EXISTS idx_rides_route     ON rides (lower(from_city), lower(to_city));
CREATE INDEX IF NOT EXISTS idx_rides_departure ON rides (departure_time);
CREATE INDEX IF NOT EXISTS idx_rides_driver    ON rides (driver_id);

CREATE TABLE IF NOT EXISTS bookings (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ride_id             UUID        NOT NULL REFERENCES rides(id) ON DELETE CASCADE,
  passenger_id        UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  seats               INTEGER     NOT NULL CHECK (seats > 0),
  total_inr           INTEGER     NOT NULL CHECK (total_inr >= 0),
  pickup_pin          CHAR(4)     NOT NULL,
  status              TEXT        NOT NULL DEFAULT 'confirmed'
                      CHECK (status IN ('pending', 'confirmed', 'in_progress', 'completed', 'cancelled')),
  cancellation_reason TEXT,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- A passenger can only hold one active booking per ride.
CREATE UNIQUE INDEX IF NOT EXISTS uq_booking_active_per_ride
  ON bookings (ride_id, passenger_id)
  WHERE status IN ('pending', 'confirmed', 'in_progress');

CREATE INDEX IF NOT EXISTS idx_bookings_passenger ON bookings (passenger_id);
CREATE INDEX IF NOT EXISTS idx_bookings_ride      ON bookings (ride_id);

CREATE TABLE IF NOT EXISTS ride_requests (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  passenger_id        UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  from_city           TEXT        NOT NULL,
  to_city             TEXT        NOT NULL,
  travel_date         DATE        NOT NULL,
  time_window         TEXT        NOT NULL DEFAULT '',
  seats               INTEGER     NOT NULL DEFAULT 1 CHECK (seats > 0),
  vehicle_pref        TEXT        NOT NULL DEFAULT 'any',
  max_budget          INTEGER,
  note                TEXT        NOT NULL DEFAULT '',
  status              TEXT        NOT NULL DEFAULT 'open'
                      CHECK (status IN ('open', 'accepted', 'completed', 'cancelled')),
  accepted_ride_id    UUID REFERENCES rides(id) ON DELETE SET NULL,
  accepted_booking_id UUID REFERENCES bookings(id) ON DELETE SET NULL,
  accepted_driver_id  UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_requests_status ON ride_requests (status, travel_date);

CREATE TABLE IF NOT EXISTS reviews (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id  UUID        NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  author_id   UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  target_id   UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  rating      INTEGER     NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     TEXT        NOT NULL DEFAULT '',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (booking_id, author_id)
);

CREATE INDEX IF NOT EXISTS idx_reviews_target ON reviews (target_id);

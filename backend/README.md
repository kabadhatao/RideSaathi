# RideSaathi API (Node.js + Express + PostgreSQL)

## Setup

```bash
cd backend
npm install
cp .env.example .env        # Windows: copy .env.example .env
docker compose up -d        # starts PostgreSQL (or point DATABASE_URL at your own)
npm run migrate             # creates tables
npm run dev                 # http://localhost:4000
```

Health check: `GET /health`

## Auth

`Authorization: Bearer <token>` (token returned by register/login).

| Method | Path | Description |
| --- | --- | --- |
| POST | `/api/auth/register` | `{name, phone, email?, password}` |
| POST | `/api/auth/login` | `{phone, password}` |
| GET | `/api/auth/me` | current user |

## Rides

| Method | Path | Description |
| --- | --- | --- |
| GET | `/api/rides` | search: `from,to,date,seats,vehicleType,womenOnly,instantBook,maxPrice,sort(time\|price\|rating),limit,offset` |
| GET | `/api/rides/mine` | rides I publish (auth) |
| GET | `/api/rides/:id` | ride detail |
| POST | `/api/rides` | publish a ride (auth) |
| PATCH | `/api/rides/:id/status` | driver: `{status: live\|completed\|cancelled}` |

## Bookings (auth)

| Method | Path | Description |
| --- | --- | --- |
| POST | `/api/bookings` | `{rideId, seats}` — seat-safe (row lock) |
| GET | `/api/bookings/mine` | my bookings as passenger (includes `pickupPin`) |
| GET | `/api/bookings/as-driver` | bookings on my rides |
| GET | `/api/bookings/:id` | detail |
| POST | `/api/bookings/:id/cancel` | `{reason?}` until trip is LIVE |
| POST | `/api/bookings/:id/verify-pin` | driver: `{pin}` → in_progress, ride goes live |

## Passenger ride requests (auth)

| Method | Path | Description |
| --- | --- | --- |
| POST | `/api/ride-requests` | post a request |
| GET | `/api/ride-requests/open` | open requests for drivers |
| GET | `/api/ride-requests/mine` | my requests (shows `acceptedPickupPin` once accepted) |
| POST | `/api/ride-requests/:id/accept` | driver: `{rideId}` → creates confirmed booking + PIN |
| POST | `/api/ride-requests/:id/cancel` | passenger cancels open request |

## Reviews

| Method | Path | Description |
| --- | --- | --- |
| POST | `/api/reviews` | `{bookingId, rating 1-5, comment}` on completed trips (auth) |
| GET | `/api/reviews/user/:id` | reviews received by a user |

Errors are JSON: `{ "error": "message", "details": [...] }`.

import cors from 'cors';
import express from 'express';

import { config } from './config.js';
import { query } from './db.js';
import { errorHandler, notFoundHandler } from './middleware/errorHandler.js';
import authRoutes from './routes/auth.js';
import bookingRoutes from './routes/bookings.js';
import requestRoutes from './routes/requests.js';
import reviewRoutes from './routes/reviews.js';
import rideRoutes from './routes/rides.js';

export function createApp() {
  const app = express();

  app.disable('x-powered-by');
  app.use(
    cors({
      origin:
        config.corsOrigin === '*'
          ? true
          : config.corsOrigin.split(',').map((o) => o.trim()),
    }),
  );
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', async (_req, res) => {
    try {
      await query('SELECT 1');
      res.json({ status: 'ok', db: 'up' });
    } catch {
      res.status(503).json({ status: 'degraded', db: 'down' });
    }
  });

  app.use('/api/auth', authRoutes);
  app.use('/api/rides', rideRoutes);
  app.use('/api/bookings', bookingRoutes);
  app.use('/api/ride-requests', requestRoutes);
  app.use('/api/reviews', reviewRoutes);

  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}

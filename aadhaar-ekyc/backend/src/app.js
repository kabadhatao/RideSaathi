import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import { config } from './config.js';
import kycRoutes from './routes/kyc.js';

export function createApp() {
  const app = express();

  app.disable('x-powered-by');
  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
    }),
  );
  app.use(
    cors({
      origin: config.corsOrigin,
      methods: ['GET', 'POST', 'OPTIONS'],
      allowedHeaders: ['Content-Type', 'Authorization', 'X-API-Key'],
    }),
  );
  app.use(express.json({ limit: '32kb' }));
  app.use(express.urlencoded({ extended: false, limit: '32kb' }));

  app.use(
    '/api/',
    rateLimit({
      windowMs: config.rateLimitWindowMs,
      max: config.rateLimitMax,
      standardHeaders: true,
      legacyHeaders: false,
      message: { error: 'Too many requests', message: 'Rate limit exceeded' },
    }),
  );

  app.get('/health', (_req, res) => {
    res.json({ ok: true, service: 'aadhaar-offline-ekyc', ts: new Date().toISOString() });
  });

  app.use('/api/kyc', kycRoutes);

  app.use((err, _req, res, _next) => {
    res.status(500).json({
      error: 'Server error',
      message: config.nodeEnv === 'development' ? err.message : 'Unexpected error',
    });
  });

  return app;
}

export default createApp;

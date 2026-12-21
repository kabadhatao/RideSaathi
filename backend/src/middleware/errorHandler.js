import { config } from '../config.js';
import { HttpError } from '../utils/httpError.js';

export function notFoundHandler(req, _res, next) {
  next(new HttpError(404, `Route not found: ${req.method} ${req.originalUrl}`));
}

// Postgres error codes we translate into friendly HTTP errors.
const PG_ERRORS = {
  '23505': [409, 'Duplicate value — record already exists'],
  '23503': [400, 'Referenced record does not exist'],
  '23514': [400, 'Value violates a data constraint'],
  '22P02': [400, 'Invalid input format'],
};

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, _req, res, _next) {
  if (err instanceof HttpError) {
    return res.status(err.status).json({
      error: err.message,
      ...(err.details ? { details: err.details } : {}),
    });
  }

  if (err?.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'Malformed JSON body' });
  }

  const mapped = err?.code && PG_ERRORS[err.code];
  if (mapped) {
    return res.status(mapped[0]).json({ error: mapped[1] });
  }

  console.error(err);
  res.status(500).json({
    error: 'Internal server error',
    ...(config.isProd ? {} : { message: err?.message }),
  });
}

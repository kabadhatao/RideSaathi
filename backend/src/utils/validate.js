import { z } from 'zod';

import { badRequest } from './httpError.js';

/** Parse [data] with a zod [schema] or throw a 400 with field errors. */
export function parse(schema, data) {
  const result = schema.safeParse(data);
  if (!result.success) {
    const details = result.error.issues.map((i) => ({
      field: i.path.join('.'),
      message: i.message,
    }));
    throw badRequest('Validation failed', details);
  }
  return result.data;
}

export const uuidParam = z.object({ id: z.uuid() });

export const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

import 'dotenv/config';

function required(name, fallback) {
  const value = process.env[name] ?? fallback;
  if (value === undefined || value === '') {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

const nodeEnv = process.env.NODE_ENV ?? 'development';

export const config = {
  nodeEnv,
  isProd: nodeEnv === 'production',
  port: Number(process.env.PORT ?? 4000),
  databaseUrl: required(
    'DATABASE_URL',
    'postgres://ridesaathi:ridesaathi@localhost:5432/ridesaathi',
  ),
  databaseSsl: process.env.DATABASE_SSL === 'true',
  jwtSecret: required(
    'JWT_SECRET',
    nodeEnv === 'production' ? undefined : 'dev-only-secret-change-me',
  ),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN ?? '7d',
  corsOrigin: process.env.CORS_ORIGIN ?? '*',
};

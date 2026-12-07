const dotenv = require('dotenv');

dotenv.config();

const config = {
  port: Number(process.env.PORT) || 4000,
  nodeEnv: process.env.NODE_ENV || 'development',
  databaseUrl:
    process.env.DATABASE_URL ||
    'postgres://postgres:postgres@localhost:5432/queueease',
  pgSsl: process.env.PGSSL === 'true',
  qrSecret:
    process.env.QR_SECRET || 'queueease-dev-qr-secret-change-in-production',
  firebaseServiceAccountPath: process.env.FIREBASE_SERVICE_ACCOUNT_PATH || '',
  firebaseServiceAccountJson: process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '',
  devAuthBypass:
    process.env.DEV_AUTH_BYPASS === 'true' &&
    process.env.NODE_ENV !== 'production',
  noShowTimeoutMinutes: Number(process.env.NO_SHOW_TIMEOUT_MINUTES) || 5,
  corsOrigin: process.env.CORS_ORIGIN || '*',
};

module.exports = config;

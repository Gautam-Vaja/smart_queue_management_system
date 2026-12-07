const { pool } = require('../config/db');
const { admin, isFirebaseReady } = require('../config/firebase');
const config = require('../config/env');
const { AppError } = require('./errorHandler');

async function defaultVerifyIdToken(idToken) {
  if (config.devAuthBypass && idToken.startsWith('dev:')) {
    const [, uid, roleHint] = idToken.split(':');
    if (!uid) {
      throw new AppError(401, 'Invalid dev auth token format', 'INVALID_TOKEN');
    }
    return {
      uid,
      email: null,
      phone_number: null,
      name: null,
      roleHint: roleHint || null,
    };
  }

  if (!isFirebaseReady()) {
    throw new AppError(
      503,
      'Firebase Admin SDK is not configured on this server',
      'AUTH_NOT_CONFIGURED'
    );
  }

  try {
    return await admin.auth().verifyIdToken(idToken);
  } catch (err) {
    throw new AppError(401, 'Invalid or expired Firebase ID token', 'INVALID_TOKEN');
  }
}

function extractBearerToken(req) {
  const header = req.headers.authorization || '';
  if (header.startsWith('Bearer ')) {
    return header.slice(7).trim();
  }
  if (config.devAuthBypass && req.headers['x-dev-uid']) {
    const role = req.headers['x-dev-role'] || '';
    return `dev:${String(req.headers['x-dev-uid']).trim()}${role ? `:${role}` : ''}`;
  }
  return null;
}

function createAuthMiddleware({
  db = pool,
  verifyIdToken = defaultVerifyIdToken,
} = {}) {
  async function requireFirebaseToken(req, _res, next) {
    try {
      const token = extractBearerToken(req);
      if (!token) {
        return next(new AppError(401, 'Authorization Bearer token required', 'UNAUTHORIZED'));
      }
      const decoded = await verifyIdToken(token);
      req.firebaseUser = {
        uid: decoded.uid,
        email: decoded.email || null,
        phone: decoded.phone_number || null,
        name: decoded.name || '',
        roleHint: decoded.roleHint || null,
      };
      return next();
    } catch (err) {
      return next(err);
    }
  }

  async function requireAuth(req, res, next) {
    try {
      const token = extractBearerToken(req);
      if (!token) {
        return next(new AppError(401, 'Authorization Bearer token required', 'UNAUTHORIZED'));
      }
      const decoded = await verifyIdToken(token);
      req.firebaseUser = {
        uid: decoded.uid,
        email: decoded.email || null,
        phone: decoded.phone_number || null,
        name: decoded.name || '',
        roleHint: decoded.roleHint || null,
      };

      const { rows } = await db.query(
        `SELECT id, firebase_uid, name, phone, email, role, fcm_token,
                notifications_enabled, preferred_language, created_at
         FROM users
         WHERE firebase_uid = $1`,
        [decoded.uid]
      );

      if (rows.length === 0) {
        return next(
          new AppError(
            401,
            'User account not found. Call POST /api/auth/login first.',
            'USER_NOT_REGISTERED'
          )
        );
      }

      req.user = rows[0];
      return next();
    } catch (err) {
      return next(err);
    }
  }

  return {
    requireFirebaseToken,
    requireAuth,
  };
}

const defaultAuth = createAuthMiddleware();

module.exports = {
  createAuthMiddleware,
  requireFirebaseToken: defaultAuth.requireFirebaseToken,
  requireAuth: defaultAuth.requireAuth,
};

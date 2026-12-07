const { pool } = require('../config/db');
const config = require('../config/env');
const { AppError } = require('../middleware/errorHandler');

function createAuthService({ db = pool } = {}) {
  async function loginOrRegister(firebaseUser, payload = {}) {
    const name =
      payload.name !== undefined && payload.name !== null
        ? String(payload.name).trim()
        : firebaseUser.name || '';
    const phone =
      payload.phone !== undefined && payload.phone !== null
        ? String(payload.phone).trim()
        : firebaseUser.phone || null;
    const email =
      payload.email !== undefined && payload.email !== null
        ? String(payload.email).trim()
        : firebaseUser.email || null;
    const fcmToken =
      payload.fcm_token !== undefined ? payload.fcm_token : null;

    // Only allow explicit role hint during local development bypass
    const initialRole =
      config.devAuthBypass &&
      ['user', 'admin', 'staff'].includes(firebaseUser.roleHint)
        ? firebaseUser.roleHint
        : 'user';

    const { rows } = await db.query(
      `INSERT INTO users (firebase_uid, name, phone, email, role, fcm_token)
       VALUES ($1, $2, $3, $4, $5, $6)
       ON CONFLICT (firebase_uid) DO UPDATE SET
         name = CASE WHEN EXCLUDED.name <> '' THEN EXCLUDED.name ELSE users.name END,
         phone = COALESCE(EXCLUDED.phone, users.phone),
         email = COALESCE(EXCLUDED.email, users.email),
         fcm_token = COALESCE(EXCLUDED.fcm_token, users.fcm_token)
       RETURNING id, firebase_uid, name, phone, email, role, fcm_token,
                 notifications_enabled, preferred_language, created_at`,
      [firebaseUser.uid, name, phone, email, initialRole, fcmToken]
    );

    return rows[0];
  }

  async function getProfile(userId) {
    const { rows } = await db.query(
      `SELECT id, firebase_uid, name, phone, email, role, fcm_token,
              notifications_enabled, preferred_language, created_at
       FROM users WHERE id = $1`,
      [userId]
    );
    if (rows.length === 0) {
      throw new AppError(404, 'User not found', 'USER_NOT_FOUND');
    }
    return rows[0];
  }

  async function updateProfile(userId, updates = {}) {
    const allowed = {};
    if (updates.name !== undefined) allowed.name = String(updates.name).trim();
    if (updates.email !== undefined) allowed.email = updates.email ? String(updates.email).trim() : null;
    if (updates.phone !== undefined) allowed.phone = updates.phone ? String(updates.phone).trim() : null;
    if (updates.fcm_token !== undefined) allowed.fcm_token = updates.fcm_token || null;
    if (updates.notifications_enabled !== undefined) {
      allowed.notifications_enabled = Boolean(updates.notifications_enabled);
    }
    if (updates.preferred_language !== undefined) {
      allowed.preferred_language = String(updates.preferred_language).trim() || 'en';
    }

    const keys = Object.keys(allowed);
    if (keys.length === 0) {
      return getProfile(userId);
    }

    const setClauses = keys.map((k, idx) => `${k} = $${idx + 2}`);
    const values = [userId, ...keys.map((k) => allowed[k])];

    const { rows } = await db.query(
      `UPDATE users
       SET ${setClauses.join(', ')}
       WHERE id = $1
       RETURNING id, firebase_uid, name, phone, email, role, fcm_token,
                 notifications_enabled, preferred_language, created_at`,
      values
    );

    if (rows.length === 0) {
      throw new AppError(404, 'User not found', 'USER_NOT_FOUND');
    }
    return rows[0];
  }

  return {
    loginOrRegister,
    getProfile,
    updateProfile,
  };
}

const defaultAuthService = createAuthService();

module.exports = {
  createAuthService,
  ...defaultAuthService,
};

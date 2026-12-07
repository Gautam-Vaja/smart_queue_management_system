const { pool } = require('../config/db');
const { admin, isFirebaseReady } = require('../config/firebase');

function createNotificationService({
  db = pool,
  messagingProvider = () => (isFirebaseReady() ? admin.messaging() : null),
} = {}) {
  async function sendPushAndLog({
    userId,
    tokenId = null,
    type = 'general',
    title,
    message,
    fcmToken = null,
    notificationsEnabled = true,
    data = {},
    dedupeByTokenAndType = false,
  }) {
    if (dedupeByTokenAndType && tokenId != null) {
      const existing = await db.query(
        `SELECT id FROM notifications_log
         WHERE token_id = $1 AND type = $2
         LIMIT 1`,
        [tokenId, type]
      );
      if (existing.rows.length > 0) {
        return { sent: false, skipped: 'duplicate' };
      }
    }

    await db.query(
      `INSERT INTO notifications_log (user_id, token_id, type, title, message)
       VALUES ($1, $2, $3, $4, $5)`,
      [userId, tokenId, type, title, message]
    );

    if (!notificationsEnabled || !fcmToken) {
      return { sent: false, logged: true, reason: 'no_fcm_token_or_disabled' };
    }

    const messaging = messagingProvider();
    if (!messaging) {
      return { sent: false, logged: true, reason: 'firebase_not_configured' };
    }

    try {
      const stringData = {};
      for (const [k, v] of Object.entries(data)) {
        if (v !== undefined && v !== null) {
          stringData[k] = String(v);
        }
      }
      const messageId = await messaging.send({
        token: fcmToken,
        notification: {
          title,
          body: message,
        },
        data: stringData,
        android: {
          priority: 'high',
          notification: {
            channelId: 'queue_alerts',
          },
        },
      });
      return { sent: true, logged: true, messageId };
    } catch (err) {
      console.warn(
        `FCM push failed for user ${userId} (token ${tokenId}): ${err.message}`
      );
      return { sent: false, logged: true, error: err.message };
    }
  }

  return { sendPushAndLog };
}

const defaultNotificationService = createNotificationService();

module.exports = {
  createNotificationService,
  ...defaultNotificationService,
};

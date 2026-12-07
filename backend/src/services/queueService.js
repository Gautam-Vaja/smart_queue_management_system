const { pool, withTransaction } = require('../config/db');
const config = require('../config/env');
const { AppError } = require('../middleware/errorHandler');
const { createSignedQrValue, parseAndVerifyQrValue } = require('../utils/qr');
const { formatTokenCode } = require('../utils/tokenFormat');
const { getTodayDateString, isServiceOpenNow } = require('../utils/time');
const defaultOrgService = require('./orgService');
const defaultSocketService = require('./socketService');
const defaultNotificationService = require('./notificationService');

function computeProgress(status, peopleAhead, totalAheadAndBefore) {
  if (status === 'called' || status === 'serving' || status === 'completed') {
    return 1.0;
  }
  if (status === 'cancelled' || status === 'skipped' || status === 'no_show') {
    return 0.0;
  }
  if (peopleAhead <= 0) return 0.92;
  const denom = Math.max(totalAheadAndBefore, peopleAhead + 1, 5);
  return Math.max(0.1, Math.min(0.9, 1 - peopleAhead / denom));
}

function getTurnStatusLabel(status, peopleAhead) {
  switch (status) {
    case 'called':
    case 'serving':
      return 'Called';
    case 'completed':
      return 'Completed';
    case 'cancelled':
      return 'Cancelled';
    case 'skipped':
      return 'Skipped';
    case 'no_show':
      return 'No Show';
    case 'waiting':
      return peopleAhead <= 2 ? 'Almost your turn' : 'Waiting';
    default:
      return status;
  }
}

function createQueueService({
  db = pool,
  orgService = defaultOrgService,
  socketService = defaultSocketService,
  notificationService = defaultNotificationService,
} = {}) {
  async function enrichTokenRow(clientOrDb, row) {
    const { rows: aheadRows } = await clientOrDb.query(
      `SELECT COUNT(*)::int AS people_ahead
       FROM tokens
       WHERE service_id = $1
         AND date = $2
         AND status = 'waiting'
         AND token_number < $3`,
      [row.service_id, row.date_str || row.date, row.token_number]
    );
    const peopleAhead =
      row.status === 'waiting' ? aheadRows[0].people_ahead : 0;

    const { rows: servingRows } = await clientOrDb.query(
      `SELECT t.token_code, c.name AS counter_name
       FROM tokens t
       LEFT JOIN counters c ON c.id = t.counter_id
       WHERE t.service_id = $1
         AND t.date = $2
         AND t.status IN ('called', 'serving')
       ORDER BY t.called_at DESC NULLS LAST, t.token_number DESC
       LIMIT 1`,
      [row.service_id, row.date_str || row.date]
    );

    const { rows: totalWaitingRows } = await clientOrDb.query(
      `SELECT COUNT(*)::int AS total_active
       FROM tokens
       WHERE service_id = $1 AND date = $2`,
      [row.service_id, row.date_str || row.date]
    );

    const effectiveAvg = await orgService.computeDynamicAvgServiceTime(
      clientOrDb,
      row.service_id,
      row.avg_service_time_min || 5
    );

    const estimatedWaitMin = peopleAhead * effectiveAvg;
    const position = row.status === 'waiting' ? peopleAhead + 1 : 0;

    return {
      ...row,
      date: row.date_str || row.date,
      people_ahead: peopleAhead,
      position,
      estimated_wait_min: estimatedWaitMin,
      effective_avg_service_time_min: effectiveAvg,
      now_serving_code: servingRows[0]?.token_code || null,
      counter_name: row.counter_name || servingRows[0]?.counter_name || 'Counter 1',
      turn_status_label: getTurnStatusLabel(row.status, peopleAhead),
      progress: computeProgress(
        row.status,
        peopleAhead,
        totalWaitingRows[0]?.total_active || 5
      ),
    };
  }

  async function bookToken({
    userId,
    serviceId,
    scheduledSlot = null,
    date = getTodayDateString(),
    now = new Date(),
  }) {
    if (!serviceId) {
      throw new AppError(400, 'service_id is required', 'VALIDATION_ERROR');
    }

    const createdToken = await withTransaction(async (client) => {
      const { rows: svcRows } = await client.query(
        `SELECT s.*, o.name AS org_name, o.address AS org_address
         FROM services s
         JOIN organizations o ON o.id = s.org_id
         WHERE s.id = $1
         FOR UPDATE OF s`,
        [serviceId]
      );

      if (svcRows.length === 0) {
        throw new AppError(404, 'Service not found', 'SERVICE_NOT_FOUND');
      }

      const service = svcRows[0];
      if (!service.is_active) {
        throw new AppError(
          400,
          'This service is currently inactive',
          'SERVICE_INACTIVE'
        );
      }

      if (!scheduledSlot && !isServiceOpenNow(service.open_time, service.close_time, now)) {
        throw new AppError(
          400,
          'This service is currently closed for walk-in tokens',
          'SERVICE_CLOSED'
        );
      }

      const { rows: duplicateRows } = await client.query(
        `SELECT id, token_code
         FROM tokens
         WHERE service_id = $1
           AND user_id = $2
           AND date = $3
           AND status IN ('waiting', 'called', 'serving')
         LIMIT 1`,
        [serviceId, userId, date]
      );

      if (duplicateRows.length > 0) {
        throw new AppError(
          409,
          `You already have an active token (${duplicateRows[0].token_code}) for this service today`,
          'ACTIVE_TOKEN_EXISTS'
        );
      }

      const { rows: maxRows } = await client.query(
        `SELECT COALESCE(MAX(token_number), 0)::int AS max_num
         FROM tokens
         WHERE service_id = $1 AND date = $2`,
        [serviceId, date]
      );
      const tokenNumber = maxRows[0].max_num + 1;
      const tokenCode = formatTokenCode(service.code_prefix, tokenNumber);

      const { rows: insertRows } = await client.query(
        `INSERT INTO tokens (
           service_id, user_id, token_number, token_code, date, status, scheduled_slot
         )
         VALUES ($1, $2, $3, $4, $5, 'waiting', $6)
         RETURNING id, service_id, user_id, counter_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date_str, status,
                   booked_at, called_at, completed_at, scheduled_slot`,
        [serviceId, userId, tokenNumber, tokenCode, date, scheduledSlot]
      );

      const inserted = insertRows[0];
      const qrCodeValue = createSignedQrValue({
        tokenId: inserted.id,
        serviceId,
        date,
      });

      await client.query(
        'UPDATE tokens SET qr_code_value = $1 WHERE id = $2',
        [qrCodeValue, inserted.id]
      );

      return enrichTokenRow(client, {
        ...inserted,
        qr_code_value: qrCodeValue,
        service_name: service.name,
        avg_service_time_min: service.avg_service_time_min,
        org_id: service.org_id,
        org_name: service.org_name,
        org_address: service.org_address,
      });
    }, db);

    socketService.emitQueueUpdated(serviceId, {
      action: 'token_booked',
      token_id: createdToken.id,
      token_code: createdToken.token_code,
    });

    return createdToken;
  }

  async function getUserTokens(userId, { filter = 'all' } = {}) {
    const conditions = ['t.user_id = $1'];
    if (filter === 'active') {
      conditions.push(`t.status IN ('waiting', 'called', 'serving')`);
    } else if (filter === 'completed') {
      conditions.push(`t.status = 'completed'`);
    } else if (filter === 'cancelled') {
      conditions.push(`t.status IN ('cancelled', 'skipped', 'no_show')`);
    }

    const { rows } = await db.query(
      `SELECT t.id, t.service_id, t.user_id, t.counter_id, t.token_number, t.token_code,
              TO_CHAR(t.date, 'YYYY-MM-DD') AS date_str, t.status,
              t.booked_at, t.called_at, t.completed_at, t.qr_code_value, t.scheduled_slot,
              s.name AS service_name, s.avg_service_time_min,
              o.id AS org_id, o.name AS org_name, o.address AS org_address,
              c.name AS counter_name
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       JOIN organizations o ON o.id = s.org_id
       LEFT JOIN counters c ON c.id = t.counter_id
       WHERE ${conditions.join(' AND ')}
       ORDER BY t.booked_at DESC`,
      [userId]
    );

    const enriched = [];
    for (const row of rows) {
      enriched.push(await enrichTokenRow(db, row));
    }
    return enriched;
  }

  async function getTokenDetails(tokenId, requestUser) {
    const { rows } = await db.query(
      `SELECT t.id, t.service_id, t.user_id, t.counter_id, t.token_number, t.token_code,
              TO_CHAR(t.date, 'YYYY-MM-DD') AS date_str, t.status,
              t.booked_at, t.called_at, t.completed_at, t.qr_code_value, t.scheduled_slot,
              s.name AS service_name, s.avg_service_time_min,
              o.id AS org_id, o.name AS org_name, o.address AS org_address,
              c.name AS counter_name,
              u.name AS user_name, u.phone AS user_phone
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       JOIN organizations o ON o.id = s.org_id
       JOIN users u ON u.id = t.user_id
       LEFT JOIN counters c ON c.id = t.counter_id
       WHERE t.id = $1`,
      [tokenId]
    );

    if (rows.length === 0) {
      throw new AppError(404, 'Token not found', 'TOKEN_NOT_FOUND');
    }

    const token = rows[0];
    if (requestUser.role === 'user' && token.user_id !== requestUser.id) {
      throw new AppError(403, 'You cannot view another user token', 'FORBIDDEN');
    }

    return enrichTokenRow(db, token);
  }

  async function cancelToken(tokenId, requestUser) {
    const updated = await withTransaction(async (client) => {
      const { rows } = await client.query(
        `SELECT id, service_id, user_id, status, token_code
         FROM tokens
         WHERE id = $1
         FOR UPDATE`,
        [tokenId]
      );

      if (rows.length === 0) {
        throw new AppError(404, 'Token not found', 'TOKEN_NOT_FOUND');
      }

      const token = rows[0];
      if (requestUser.role === 'user' && token.user_id !== requestUser.id) {
        throw new AppError(403, 'You cannot cancel another user token', 'FORBIDDEN');
      }

      if (!['waiting', 'called'].includes(token.status)) {
        throw new AppError(
          400,
          `Cannot cancel a token with status '${token.status}'`,
          'INVALID_STATUS_TRANSITION'
        );
      }

      const { rows: resRows } = await client.query(
        `UPDATE tokens
         SET status = 'cancelled'
         WHERE id = $1
         RETURNING id, service_id, user_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date, status, scheduled_slot`,
        [tokenId]
      );
      return resRows[0];
    }, db);

    socketService.emitQueueUpdated(updated.service_id, {
      action: 'token_cancelled',
      token_id: updated.id,
      token_code: updated.token_code,
    });

    return updated;
  }

  async function rescheduleToken(
    tokenId,
    requestUser,
    { scheduledSlot = null, requeue = false } = {}
  ) {
    const updated = await withTransaction(async (client) => {
      const { rows } = await client.query(
        `SELECT t.id, t.service_id, t.user_id, t.status, t.token_number, t.token_code,
                TO_CHAR(t.date, 'YYYY-MM-DD') AS date_str, s.code_prefix
         FROM tokens t
         JOIN services s ON s.id = t.service_id
         WHERE t.id = $1
         FOR UPDATE OF t`,
        [tokenId]
      );

      if (rows.length === 0) {
        throw new AppError(404, 'Token not found', 'TOKEN_NOT_FOUND');
      }

      const token = rows[0];
      if (requestUser.role === 'user' && token.user_id !== requestUser.id) {
        throw new AppError(403, 'You cannot reschedule another user token', 'FORBIDDEN');
      }

      if (token.status !== 'waiting') {
        throw new AppError(
          400,
          `Only waiting tokens can be rescheduled (current status: '${token.status}')`,
          'INVALID_STATUS_TRANSITION'
        );
      }

      let nextNum = token.token_number;
      let nextCode = token.token_code;

      if (requeue) {
        await client.query('SELECT id FROM services WHERE id = $1 FOR UPDATE', [
          token.service_id,
        ]);
        const { rows: maxRows } = await client.query(
          `SELECT COALESCE(MAX(token_number), 0)::int AS max_num
           FROM tokens
           WHERE service_id = $1 AND date = $2`,
          [token.service_id, token.date_str]
        );
        nextNum = maxRows[0].max_num + 1;
        nextCode = formatTokenCode(token.code_prefix, nextNum);
      }

      const { rows: resRows } = await client.query(
        `UPDATE tokens
         SET scheduled_slot = COALESCE($1, scheduled_slot),
             token_number = $2,
             token_code = $3
         WHERE id = $4
         RETURNING id, service_id, user_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date, status, scheduled_slot`,
        [scheduledSlot, nextNum, nextCode, tokenId]
      );

      return resRows[0];
    }, db);

    socketService.emitQueueUpdated(updated.service_id, {
      action: 'token_rescheduled',
      token_id: updated.id,
      token_code: updated.token_code,
    });

    return updated;
  }

  async function verifyQrForCheckin(qrCodeValue, { today = getTodayDateString() } = {}) {
    const parsed = parseAndVerifyQrValue(qrCodeValue);
    if (!parsed.valid) {
      throw new AppError(400, parsed.reason, 'INVALID_QR');
    }

    if (parsed.date !== today) {
      throw new AppError(
        400,
        `This token QR belongs to ${parsed.date}, not today (${today})`,
        'QR_EXPIRED_DATE'
      );
    }

    const { rows } = await db.query(
      `SELECT t.id, t.service_id, t.user_id, t.token_number, t.token_code,
              TO_CHAR(t.date, 'YYYY-MM-DD') AS date, t.status, t.scheduled_slot,
              u.name AS user_name, u.phone AS user_phone,
              s.name AS service_name, o.name AS org_name
       FROM tokens t
       JOIN users u ON u.id = t.user_id
       JOIN services s ON s.id = t.service_id
       JOIN organizations o ON o.id = s.org_id
       WHERE t.id = $1 AND t.service_id = $2`,
      [parsed.tokenId, parsed.serviceId]
    );

    if (rows.length === 0) {
      throw new AppError(404, 'Token matching QR code not found', 'TOKEN_NOT_FOUND');
    }

    const token = rows[0];
    if (!['waiting', 'called'].includes(token.status)) {
      throw new AppError(
        400,
        `Token ${token.token_code} cannot be checked in (status: ${token.status})`,
        'TOKEN_ALREADY_USED'
      );
    }

    return token;
  }

  async function checkInByQr(
    qrCodeValue,
    { counterId = null, today = getTodayDateString() } = {}
  ) {
    const parsed = parseAndVerifyQrValue(qrCodeValue);
    if (!parsed.valid) {
      throw new AppError(400, parsed.reason, 'INVALID_QR');
    }
    if (parsed.date !== today) {
      throw new AppError(
        400,
        `This token QR belongs to ${parsed.date}, not today (${today})`,
        'QR_EXPIRED_DATE'
      );
    }

    const checkedIn = await withTransaction(async (client) => {
      const { rows } = await client.query(
        `SELECT t.id, t.service_id, t.user_id, t.token_number, t.token_code,
                TO_CHAR(t.date, 'YYYY-MM-DD') AS date_str, t.status, t.counter_id
         FROM tokens t
         WHERE t.id = $1 AND t.service_id = $2
         FOR UPDATE`,
        [parsed.tokenId, parsed.serviceId]
      );

      if (rows.length === 0) {
        throw new AppError(404, 'Token not found', 'TOKEN_NOT_FOUND');
      }

      const token = rows[0];
      if (token.date_str !== today) {
        throw new AppError(400, 'Token is not valid for today', 'QR_EXPIRED_DATE');
      }
      if (!['waiting', 'called'].includes(token.status)) {
        throw new AppError(
          400,
          `Token ${token.token_code} cannot be checked in (status: ${token.status})`,
          'TOKEN_ALREADY_USED'
        );
      }

      let resolvedCounterId = counterId || token.counter_id;
      if (!resolvedCounterId) {
        const { rows: counterRows } = await client.query(
          `SELECT id FROM counters
           WHERE service_id = $1 AND is_active = TRUE
           ORDER BY id ASC LIMIT 1`,
          [token.service_id]
        );
        resolvedCounterId = counterRows[0]?.id || null;
      }

      const { rows: updatedRows } = await client.query(
        `UPDATE tokens
         SET status = 'serving',
             called_at = COALESCE(called_at, NOW()),
             counter_id = $2
         WHERE id = $1
         RETURNING id, service_id, user_id, counter_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date, status, called_at`,
        [token.id, resolvedCounterId]
      );

      const { rows: detailRows } = await client.query(
        `SELECT u.name AS user_name, s.name AS service_name, o.name AS org_name,
                c.name AS counter_name
         FROM tokens t
         JOIN users u ON u.id = t.user_id
         JOIN services s ON s.id = t.service_id
         JOIN organizations o ON o.id = s.org_id
         LEFT JOIN counters c ON c.id = t.counter_id
         WHERE t.id = $1`,
        [token.id]
      );

      return {
        ...updatedRows[0],
        ...detailRows[0],
      };
    }, db);

    socketService.emitQueueUpdated(checkedIn.service_id, {
      action: 'token_checked_in',
      token_id: checkedIn.id,
      token_code: checkedIn.token_code,
    });

    return checkedIn;
  }

  async function callNextToken(
    serviceId,
    { counterId = null, date = getTodayDateString() } = {}
  ) {
    const result = await withTransaction(async (client) => {
      const { rows: svcRows } = await client.query(
        `SELECT s.id, s.name AS service_name, o.name AS org_name
         FROM services s
         JOIN organizations o ON o.id = s.org_id
         WHERE s.id = $1
         FOR UPDATE OF s`,
        [serviceId]
      );

      if (svcRows.length === 0) {
        throw new AppError(404, 'Service not found', 'SERVICE_NOT_FOUND');
      }
      const service = svcRows[0];

      const { rows: nextRows } = await client.query(
        `SELECT t.id, t.user_id, t.token_number, t.token_code,
                u.name AS user_name, u.fcm_token, u.notifications_enabled
         FROM tokens t
         JOIN users u ON u.id = t.user_id
         WHERE t.service_id = $1
           AND t.date = $2
           AND t.status = 'waiting'
         ORDER BY t.token_number ASC
         LIMIT 1
         FOR UPDATE OF t`,
        [serviceId, date]
      );

      if (nextRows.length === 0) {
        return {
          called_token: null,
          near_turn_tokens: [],
          service,
          counter_name: null,
        };
      }

      const nextToken = nextRows[0];
      let resolvedCounterId = counterId;
      let counterName = 'Counter 1';

      if (resolvedCounterId) {
        const { rows: cRows } = await client.query(
          'SELECT id, name FROM counters WHERE id = $1 AND service_id = $2',
          [resolvedCounterId, serviceId]
        );
        if (cRows.length > 0) counterName = cRows[0].name;
      } else {
        const { rows: cRows } = await client.query(
          `SELECT id, name FROM counters
           WHERE service_id = $1 AND is_active = TRUE
           ORDER BY id ASC LIMIT 1`,
          [serviceId]
        );
        if (cRows.length > 0) {
          resolvedCounterId = cRows[0].id;
          counterName = cRows[0].name;
        }
      }

      const { rows: updatedRows } = await client.query(
        `UPDATE tokens
         SET status = 'called',
             called_at = NOW(),
             counter_id = $2
         WHERE id = $1
         RETURNING id, service_id, user_id, counter_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date, status, called_at`,
        [nextToken.id, resolvedCounterId]
      );

      // Find upcoming waiting tokens to notify users who are 2 or 3 positions away
      const { rows: upcomingRows } = await client.query(
        `SELECT t.id, t.user_id, t.token_number, t.token_code,
                u.fcm_token, u.notifications_enabled
         FROM tokens t
         JOIN users u ON u.id = t.user_id
         WHERE t.service_id = $1
           AND t.date = $2
           AND t.status = 'waiting'
           AND t.token_number > $3
         ORDER BY t.token_number ASC
         LIMIT 3`,
        [serviceId, date, nextToken.token_number]
      );

      const nearTurnTokens = upcomingRows
        .map((row, idx) => ({ ...row, positions_away: idx + 1 }))
        .filter((row) => row.positions_away === 2 || row.positions_away === 3);

      return {
        called_token: {
          ...updatedRows[0],
          user_name: nextToken.user_name,
          fcm_token: nextToken.fcm_token,
          notifications_enabled: nextToken.notifications_enabled,
          counter_name: counterName,
          service_name: service.service_name,
          org_name: service.org_name,
        },
        near_turn_tokens: nearTurnTokens,
        service,
        counter_name: counterName,
      };
    }, db);

    if (!result.called_token) {
      return {
        called_token: null,
        message: 'No waiting tokens in queue',
      };
    }

    const ct = result.called_token;
    socketService.emitTokenCalled(serviceId, ct.user_id, {
      token_id: ct.id,
      token_code: ct.token_code,
      counter_name: ct.counter_name,
      service_name: ct.service_name,
    });

    socketService.emitQueueUpdated(serviceId, {
      action: 'token_called',
      token_id: ct.id,
      token_code: ct.token_code,
      counter_name: ct.counter_name,
    });

    await notificationService.sendPushAndLog({
      userId: ct.user_id,
      tokenId: ct.id,
      type: 'token_called',
      title: 'Your turn now!',
      message: `Token ${ct.token_code} for ${ct.service_name} at ${ct.org_name} is called. Please proceed to ${ct.counter_name}.`,
      fcmToken: ct.fcm_token,
      notificationsEnabled: ct.notifications_enabled,
      data: {
        token_id: ct.id,
        service_id: serviceId,
        status: 'called',
      },
    });

    for (const near of result.near_turn_tokens) {
      await notificationService.sendPushAndLog({
        userId: near.user_id,
        tokenId: near.id,
        type: 'turn_near',
        title: 'Your turn is near!',
        message: `Token ${near.token_code} for ${ct.service_name} is ${near.positions_away} positions away.`,
        fcmToken: near.fcm_token,
        notificationsEnabled: near.notifications_enabled,
        dedupeByTokenAndType: true,
        data: {
          token_id: near.id,
          service_id: serviceId,
          positions_away: near.positions_away,
        },
      });
    }

    return {
      called_token: ct,
      notified_near_count: result.near_turn_tokens.length,
    };
  }

  async function completeToken(tokenId) {
    const updated = await withTransaction(async (client) => {
      const { rows } = await client.query(
        'SELECT id, service_id, status, token_code FROM tokens WHERE id = $1 FOR UPDATE',
        [tokenId]
      );
      if (rows.length === 0) {
        throw new AppError(404, 'Token not found', 'TOKEN_NOT_FOUND');
      }
      const token = rows[0];
      if (!['waiting', 'called', 'serving'].includes(token.status)) {
        throw new AppError(
          400,
          `Cannot complete token with status '${token.status}'`,
          'INVALID_STATUS_TRANSITION'
        );
      }

      const { rows: resRows } = await client.query(
        `UPDATE tokens
         SET status = 'completed',
             called_at = COALESCE(called_at, NOW()),
             completed_at = NOW()
         WHERE id = $1
         RETURNING id, service_id, user_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date, status, called_at, completed_at`,
        [tokenId]
      );
      return resRows[0];
    }, db);

    socketService.emitQueueUpdated(updated.service_id, {
      action: 'token_completed',
      token_id: updated.id,
      token_code: updated.token_code,
    });

    return updated;
  }

  async function skipToken(tokenId, { status = 'skipped' } = {}) {
    const targetStatus = status === 'no_show' ? 'no_show' : 'skipped';

    const updated = await withTransaction(async (client) => {
      const { rows } = await client.query(
        'SELECT id, service_id, status, token_code FROM tokens WHERE id = $1 FOR UPDATE',
        [tokenId]
      );
      if (rows.length === 0) {
        throw new AppError(404, 'Token not found', 'TOKEN_NOT_FOUND');
      }
      const token = rows[0];
      if (!['waiting', 'called', 'serving'].includes(token.status)) {
        throw new AppError(
          400,
          `Cannot skip token with status '${token.status}'`,
          'INVALID_STATUS_TRANSITION'
        );
      }

      const { rows: resRows } = await client.query(
        `UPDATE tokens
         SET status = $2
         WHERE id = $1
         RETURNING id, service_id, user_id, token_number, token_code,
                   TO_CHAR(date, 'YYYY-MM-DD') AS date, status`,
        [tokenId, targetStatus]
      );
      return resRows[0];
    }, db);

    socketService.emitQueueUpdated(updated.service_id, {
      action: 'token_skipped',
      token_id: updated.id,
      token_code: updated.token_code,
    });

    return updated;
  }

  async function autoSkipExpiredCalledTokens(
    timeoutMinutes = config.noShowTimeoutMinutes
  ) {
    const { rows: expired } = await db.query(
      `UPDATE tokens
       SET status = 'no_show'
       WHERE status = 'called'
         AND called_at IS NOT NULL
         AND called_at <= NOW() - ($1 || ' minutes')::interval
       RETURNING id, service_id, user_id, token_code`,
      [String(timeoutMinutes)]
    );

    const affectedServices = new Set();
    for (const t of expired) {
      affectedServices.add(t.service_id);
    }

    for (const serviceId of affectedServices) {
      socketService.emitQueueUpdated(serviceId, {
        action: 'auto_no_show',
      });
    }

    return expired;
  }

  async function closeExpiredDayTokens(today = getTodayDateString()) {
    const { rows } = await db.query(
      `UPDATE tokens
       SET status = 'no_show'
       WHERE date < $1
         AND status IN ('waiting', 'called', 'serving')
       RETURNING id, service_id`,
      [today]
    );
    return rows;
  }

  return {
    bookToken,
    getUserTokens,
    getTokenDetails,
    cancelToken,
    rescheduleToken,
    verifyQrForCheckin,
    checkInByQr,
    callNextToken,
    completeToken,
    skipToken,
    autoSkipExpiredCalledTokens,
    closeExpiredDayTokens,
  };
}

const defaultQueueService = createQueueService();

module.exports = {
  createQueueService,
  ...defaultQueueService,
};

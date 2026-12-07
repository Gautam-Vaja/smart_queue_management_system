const test = require('node:test');
const assert = require('node:assert/strict');
const { createQueueService } = require('../src/services/queueService');
const { createSignedQrValue } = require('../src/utils/qr');
const { getTodayDateString } = require('../src/utils/time');

function createFakePgPool(initialState = {}) {
  const state = {
    services: initialState.services || [
      {
        id: 1,
        org_id: 1,
        org_name: 'City Hospital',
        org_address: '142 Healthcare Blvd',
        name: 'OPD',
        code_prefix: 'A',
        avg_service_time_min: 5,
        open_time: '00:00',
        close_time: '23:59',
        is_active: true,
      },
    ],
    users: initialState.users || [
      { id: 1, name: 'Gautam', phone: '+919876543210', fcm_token: 'fcm-1', notifications_enabled: true },
      { id: 2, name: 'Aarav', phone: '+919811112233', fcm_token: 'fcm-2', notifications_enabled: true },
      { id: 3, name: 'Neha', phone: '+919822223344', fcm_token: 'fcm-3', notifications_enabled: true },
      { id: 4, name: 'Rohan', phone: '+919833334455', fcm_token: 'fcm-4', notifications_enabled: true },
    ],
    counters: initialState.counters || [
      { id: 1, service_id: 1, name: 'Counter 1', is_active: true },
    ],
    tokens: initialState.tokens || [],
    nextTokenId: 1,
    txLog: [],
  };

  function runQuery(sql, params = []) {
    const normalized = sql.replace(/\s+/g, ' ').trim();

    if (normalized === 'BEGIN' || normalized === 'COMMIT' || normalized === 'ROLLBACK') {
      state.txLog.push(normalized);
      return { rows: [], rowCount: 0 };
    }

    if (normalized.includes('FROM services s JOIN organizations o') && normalized.includes('FOR UPDATE OF s')) {
      const svc = state.services.find((s) => s.id === Number(params[0]));
      return { rows: svc ? [{ ...svc }] : [] };
    }

    if (normalized.includes('FROM tokens') && normalized.includes('status IN (\'waiting\', \'called\', \'serving\')')) {
      const [serviceId, userId, date] = params;
      const found = state.tokens.filter(
        (t) =>
          t.service_id === Number(serviceId) &&
          t.user_id === Number(userId) &&
          t.date === date &&
          ['waiting', 'called', 'serving'].includes(t.status)
      );
      return { rows: found.slice(0, 1) };
    }

    if (normalized.includes('COALESCE(MAX(token_number), 0)::int AS max_num')) {
      const [serviceId, date] = params;
      const matching = state.tokens.filter(
        (t) => t.service_id === Number(serviceId) && t.date === date
      );
      const maxNum = matching.reduce((max, t) => Math.max(max, t.token_number), 0);
      return { rows: [{ max_num: maxNum }] };
    }

    if (normalized.startsWith('INSERT INTO tokens')) {
      const [serviceId, userId, tokenNumber, tokenCode, date, scheduledSlot] = params;
      const token = {
        id: state.nextTokenId++,
        service_id: Number(serviceId),
        user_id: Number(userId),
        counter_id: null,
        token_number: tokenNumber,
        token_code: tokenCode,
        date,
        date_str: date,
        status: 'waiting',
        booked_at: new Date().toISOString(),
        called_at: null,
        completed_at: null,
        qr_code_value: null,
        scheduled_slot: scheduledSlot,
      };
      state.tokens.push(token);
      return { rows: [{ ...token }] };
    }

    if (normalized.startsWith('UPDATE tokens SET qr_code_value = $1 WHERE id = $2')) {
      const [qr, id] = params;
      const tok = state.tokens.find((t) => t.id === Number(id));
      if (tok) tok.qr_code_value = qr;
      return { rows: [] };
    }

    if (normalized.includes('COUNT(*)::int AS people_ahead')) {
      const [serviceId, date, tokenNumber] = params;
      const ahead = state.tokens.filter(
        (t) =>
          t.service_id === Number(serviceId) &&
          t.date === date &&
          t.status === 'waiting' &&
          t.token_number < Number(tokenNumber)
      ).length;
      return { rows: [{ people_ahead: ahead }] };
    }

    if (normalized.includes('FROM tokens t LEFT JOIN counters c') && normalized.includes("t.status IN ('called', 'serving')")) {
      const [serviceId, date] = params;
      const serving = state.tokens.filter(
        (t) =>
          t.service_id === Number(serviceId) &&
          t.date === date &&
          ['called', 'serving'].includes(t.status)
      );
      const last = serving[serving.length - 1];
      return { rows: last ? [{ token_code: last.token_code, counter_name: 'Counter 1' }] : [] };
    }

    if (normalized.includes('COUNT(*)::int AS total_active')) {
      const [serviceId, date] = params;
      const count = state.tokens.filter(
        (t) => t.service_id === Number(serviceId) && t.date === date
      ).length;
      return { rows: [{ total_active: count }] };
    }

    if (normalized.includes('FROM tokens t JOIN users u ON u.id = t.user_id') && normalized.includes("t.status = 'waiting' ORDER BY t.token_number ASC LIMIT 1 FOR UPDATE OF t")) {
      const [serviceId, date] = params;
      const waiting = state.tokens
        .filter((t) => t.service_id === Number(serviceId) && t.date === date && t.status === 'waiting')
        .sort((a, b) => a.token_number - b.token_number);
      if (waiting.length === 0) return { rows: [] };
      const first = waiting[0];
      const user = state.users.find((u) => u.id === first.user_id);
      return {
        rows: [{
          ...first,
          user_name: user.name,
          fcm_token: user.fcm_token,
          notifications_enabled: user.notifications_enabled,
        }],
      };
    }

    if (normalized.includes('FROM counters WHERE service_id = $1 AND is_active = TRUE')) {
      const c = state.counters.find((x) => x.service_id === Number(params[0]) && x.is_active);
      return { rows: c ? [c] : [] };
    }

    if (normalized.startsWith("UPDATE tokens SET status = 'called'")) {
      const [tokenId, counterId] = params;
      const tok = state.tokens.find((t) => t.id === Number(tokenId));
      tok.status = 'called';
      tok.called_at = new Date().toISOString();
      tok.counter_id = counterId;
      return { rows: [{ ...tok }] };
    }

    if (normalized.includes('AND t.token_number > $3 ORDER BY t.token_number ASC LIMIT 3')) {
      const [serviceId, date, tokenNumber] = params;
      const upcoming = state.tokens
        .filter(
          (t) =>
            t.service_id === Number(serviceId) &&
            t.date === date &&
            t.status === 'waiting' &&
            t.token_number > Number(tokenNumber)
        )
        .sort((a, b) => a.token_number - b.token_number)
        .slice(0, 3)
        .map((t) => {
          const user = state.users.find((u) => u.id === t.user_id);
          return {
            ...t,
            fcm_token: user.fcm_token,
            notifications_enabled: user.notifications_enabled,
          };
        });
      return { rows: upcoming };
    }

    if (normalized.includes('FROM tokens t WHERE t.id = $1 AND t.service_id = $2 FOR UPDATE')) {
      const [tokenId, serviceId] = params;
      const tok = state.tokens.find(
        (t) => t.id === Number(tokenId) && t.service_id === Number(serviceId)
      );
      return { rows: tok ? [{ ...tok }] : [] };
    }

    if (normalized.startsWith("UPDATE tokens SET status = 'serving'")) {
      const [tokenId, counterId] = params;
      const tok = state.tokens.find((t) => t.id === Number(tokenId));
      tok.status = 'serving';
      tok.called_at = tok.called_at || new Date().toISOString();
      tok.counter_id = counterId;
      return { rows: [{ ...tok }] };
    }

    if (normalized.includes('SELECT u.name AS user_name, s.name AS service_name')) {
      const tok = state.tokens.find((t) => t.id === Number(params[0]));
      const user = state.users.find((u) => u.id === tok.user_id);
      const svc = state.services.find((s) => s.id === tok.service_id);
      return {
        rows: [{
          user_name: user.name,
          service_name: svc.name,
          org_name: svc.org_name,
          counter_name: 'Counter 1',
        }],
      };
    }

    if (normalized.includes('SELECT id, service_id, user_id, status, token_code FROM tokens WHERE id = $1 FOR UPDATE')) {
      const tok = state.tokens.find((t) => t.id === Number(params[0]));
      return { rows: tok ? [{ ...tok }] : [] };
    }

    if (normalized.startsWith("UPDATE tokens SET status = 'cancelled'")) {
      const tok = state.tokens.find((t) => t.id === Number(params[0]));
      tok.status = 'cancelled';
      return { rows: [{ ...tok }] };
    }

    throw new Error(`Unhandled SQL in fake pool: ${normalized}`);
  }

  return {
    state,
    query: async (sql, params) => runQuery(sql, params),
    connect: async () => ({
      query: async (sql, params) => runQuery(sql, params),
      release: () => {},
    }),
  };
}

test('bookToken allocates sequential tokens inside transaction and prevents duplicate active tokens', async () => {
  const fakeDb = createFakePgPool();
  const socketEvents = [];
  const notifications = [];

  const queueService = createQueueService({
    db: fakeDb,
    orgService: {
      computeDynamicAvgServiceTime: async () => 6,
    },
    socketService: {
      emitQueueUpdated: (serviceId, payload) =>
        socketEvents.push({ event: 'queue_updated', serviceId, payload }),
      emitTokenCalled: (serviceId, userId, payload) =>
        socketEvents.push({ event: 'token_called', serviceId, userId, payload }),
    },
    notificationService: {
      sendPushAndLog: async (payload) => {
        notifications.push(payload);
        return { sent: true };
      },
    },
  });

  const t1 = await queueService.bookToken({ userId: 1, serviceId: 1 });
  assert.equal(t1.token_code, 'A-001');
  assert.equal(t1.people_ahead, 0);
  assert.equal(t1.position, 1);
  assert.equal(t1.estimated_wait_min, 0);
  assert.deepEqual(fakeDb.state.txLog.slice(0, 2), ['BEGIN', 'COMMIT']);

  const t2 = await queueService.bookToken({ userId: 2, serviceId: 1 });
  assert.equal(t2.token_code, 'A-002');
  assert.equal(t2.people_ahead, 1);
  assert.equal(t2.estimated_wait_min, 6);

  await assert.rejects(
    () => queueService.bookToken({ userId: 1, serviceId: 1 }),
    (err) => err.code === 'ACTIVE_TOKEN_EXISTS'
  );
  assert.equal(fakeDb.state.txLog.includes('ROLLBACK'), true);
});

test('callNextToken emits socket events and notifies called user + near-turn users', async () => {
  const fakeDb = createFakePgPool();
  const socketEvents = [];
  const notifications = [];

  const queueService = createQueueService({
    db: fakeDb,
    orgService: { computeDynamicAvgServiceTime: async () => 5 },
    socketService: {
      emitQueueUpdated: (serviceId, payload) =>
        socketEvents.push({ event: 'queue_updated', serviceId, payload }),
      emitTokenCalled: (serviceId, userId, payload) =>
        socketEvents.push({ event: 'token_called', serviceId, userId, payload }),
    },
    notificationService: {
      sendPushAndLog: async (payload) => {
        notifications.push(payload);
        return { sent: true };
      },
    },
  });

  await queueService.bookToken({ userId: 1, serviceId: 1 });
  await queueService.bookToken({ userId: 2, serviceId: 1 });
  await queueService.bookToken({ userId: 3, serviceId: 1 });
  await queueService.bookToken({ userId: 4, serviceId: 1 });

  const res = await queueService.callNextToken(1);
  assert.equal(res.called_token.token_code, 'A-001');
  assert.equal(res.notified_near_count, 2);

  assert.equal(socketEvents.some((e) => e.event === 'token_called' && e.userId === 1), true);
  assert.equal(notifications.some((n) => n.type === 'token_called' && n.userId === 1), true);
  assert.equal(notifications.some((n) => n.type === 'turn_near' && n.userId === 3), true);
  assert.equal(notifications.some((n) => n.type === 'turn_near' && n.userId === 4), true);
});

test('checkInByQr validates QR signature, today date, and prevents double check-in', async () => {
  const fakeDb = createFakePgPool();
  const queueService = createQueueService({
    db: fakeDb,
    orgService: { computeDynamicAvgServiceTime: async () => 5 },
    socketService: { emitQueueUpdated: () => {}, emitTokenCalled: () => {} },
    notificationService: { sendPushAndLog: async () => ({ sent: true }) },
  });

  const booked = await queueService.bookToken({ userId: 1, serviceId: 1 });
  const checkedIn = await queueService.checkInByQr(booked.qr_code_value);
  assert.equal(checkedIn.status, 'serving');
  assert.equal(checkedIn.token_code, 'A-001');

  await assert.rejects(
    () => queueService.checkInByQr(booked.qr_code_value),
    (err) => err.code === 'TOKEN_ALREADY_USED'
  );

  const staleQr = createSignedQrValue({
    tokenId: booked.id,
    serviceId: 1,
    date: '2020-01-01',
  });
  await assert.rejects(
    () => queueService.checkInByQr(staleQr, { today: getTodayDateString() }),
    (err) => err.code === 'QR_EXPIRED_DATE'
  );
});

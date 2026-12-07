const test = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
const { createApp } = require('../src/app');
const { createAuthController } = require('../src/controllers/authController');
const { createOrgController } = require('../src/controllers/orgController');
const { createTokenController } = require('../src/controllers/tokenController');
const { createAdminController } = require('../src/controllers/adminController');

function createTestApp() {
  const users = {
    'uid-user': { id: 1, firebase_uid: 'uid-user', name: 'Gautam', role: 'user' },
    'uid-admin': { id: 2, firebase_uid: 'uid-admin', name: 'Admin', role: 'admin' },
  };

  const authMiddleware = {
    requireFirebaseToken: (req, _res, next) => {
      const uid = req.headers['x-test-uid'] || 'uid-user';
      req.firebaseUser = { uid, name: 'Gautam', email: 'gautam@example.com' };
      next();
    },
    requireAuth: (req, res, next) => {
      const uid = req.headers['x-test-uid'];
      if (!uid || !users[uid]) {
        return res.status(401).json({ success: false, error: { code: 'UNAUTHORIZED' } });
      }
      req.user = users[uid];
      next();
    },
  };

  const authService = {
    loginOrRegister: async (fb) => users[fb.uid] || { id: 3, firebase_uid: fb.uid, role: 'user' },
    getProfile: async (id) => Object.values(users).find((u) => u.id === id),
    updateProfile: async (id, body) => ({ ...Object.values(users).find((u) => u.id === id), ...body }),
  };

  const orgService = {
    listOrganizations: async () => [{ id: 1, name: 'City Hospital', type: 'hospital' }],
    getOrganizationById: async (id) => ({ id, name: 'City Hospital', type: 'hospital' }),
    listServicesByOrg: async () => [{ id: 1, name: 'OPD', current_queue_count: 3, estimated_wait_min: 15 }],
  };

  const queueService = {
    bookToken: async ({ userId, serviceId }) => ({ id: 10, user_id: userId, service_id: serviceId, token_code: 'A-004' }),
    getUserTokens: async () => [{ id: 10, token_code: 'A-004', status: 'waiting' }],
    getTokenDetails: async (id) => ({ id, token_code: 'A-004', people_ahead: 2 }),
    cancelToken: async (id) => ({ id, status: 'cancelled' }),
    rescheduleToken: async (id, _u, opts) => ({ id, scheduled_slot: opts.scheduledSlot }),
    verifyQrForCheckin: async () => ({ id: 10, token_code: 'A-004', user_name: 'Gautam' }),
    checkInByQr: async () => ({ id: 10, token_code: 'A-004', status: 'serving' }),
    callNextToken: async () => ({ called_token: { id: 10, token_code: 'A-004', status: 'called' } }),
    completeToken: async (id) => ({ id, status: 'completed' }),
    skipToken: async (id) => ({ id, status: 'skipped' }),
  };

  const adminService = {
    getDashboardStats: async () => ({ total_tokens_today: 12, waiting_count: 4, served_count: 8, avg_wait_time_min: 7 }),
    getServiceQueue: async (serviceId) => ({ service: { id: serviceId }, now_serving: null, waiting_list: [] }),
    listAllServices: async () => [{ id: 1, name: 'OPD' }],
    createService: async (body) => ({ id: 2, ...body }),
    updateService: async (id, body) => ({ id, ...body }),
    deleteService: async (id) => ({ deleted: true, id }),
    getReports: async () => ({ total_tokens: 40, avg_waiting_time_min: 8, no_show_rate: 5.0 }),
  };

  return createApp({
    auth: { authMiddleware, controller: createAuthController({ authService }) },
    org: { controller: createOrgController({ orgService }) },
    token: { authMiddleware, controller: createTokenController({ queueService }) },
    admin: {
      authMiddleware,
      controller: createAdminController({ adminService, queueService }),
    },
  });
}

test('GET /api/health returns 200', async () => {
  const app = createTestApp();
  const res = await request(app).get('/api/health');
  assert.equal(res.status, 200);
  assert.equal(res.body.success, true);
});

test('POST /api/auth/login and GET /api/organizations work', async () => {
  const app = createTestApp();
  const loginRes = await request(app).post('/api/auth/login').set('x-test-uid', 'uid-user');
  assert.equal(loginRes.status, 200);
  assert.equal(loginRes.body.data.role, 'user');

  const orgRes = await request(app).get('/api/organizations');
  assert.equal(orgRes.status, 200);
  assert.equal(orgRes.body.data[0].name, 'City Hospital');
});

test('User cannot access admin endpoints while admin can', async () => {
  const app = createTestApp();

  const forbidden = await request(app)
    .post('/api/admin/queue/1/call-next')
    .set('x-test-uid', 'uid-user');
  assert.equal(forbidden.status, 403);

  const allowed = await request(app)
    .post('/api/admin/queue/1/call-next')
    .set('x-test-uid', 'uid-admin');
  assert.equal(allowed.status, 200);
  assert.equal(allowed.body.data.called_token.token_code, 'A-004');
});

test('Token booking and check-in endpoints enforce auth and roles', async () => {
  const app = createTestApp();

  const unauth = await request(app).post('/api/tokens').send({ service_id: 1 });
  assert.equal(unauth.status, 401);

  const booked = await request(app)
    .post('/api/tokens')
    .set('x-test-uid', 'uid-user')
    .send({ service_id: 1 });
  assert.equal(booked.status, 201);
  assert.equal(booked.body.data.token_code, 'A-004');

  const checkinDenied = await request(app)
    .post('/api/tokens/checkin')
    .set('x-test-uid', 'uid-user')
    .send({ qr_code_value: 'QE1:10:1:2026-12-07:abc' });
  assert.equal(checkinDenied.status, 403);

  const checkinOk = await request(app)
    .post('/api/tokens/checkin')
    .set('x-test-uid', 'uid-admin')
    .send({ qr_code_value: 'QE1:10:1:2026-12-07:abc' });
  assert.equal(checkinOk.status, 200);
  assert.equal(checkinOk.body.data.status, 'serving');
});

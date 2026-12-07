const express = require('express');
const { createAuthRouter } = require('./authRoutes');
const { createOrgRouter } = require('./orgRoutes');
const { createTokenRouter } = require('./tokenRoutes');
const { createAdminRouter } = require('./adminRoutes');

function createApiRouter(deps = {}) {
  const router = express.Router();

  router.get('/health', (_req, res) => {
    res.json({
      success: true,
      service: 'queueease-api',
      timestamp: new Date().toISOString(),
    });
  });

  router.use('/auth', createAuthRouter(deps.auth));
  router.use('/organizations', createOrgRouter(deps.org));
  router.use('/tokens', createTokenRouter(deps.token));
  router.use('/admin', createAdminRouter(deps.admin));

  return router;
}

module.exports = { createApiRouter };

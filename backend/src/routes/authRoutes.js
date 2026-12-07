const express = require('express');
const { requireFirebaseToken, requireAuth } = require('../middleware/auth');
const authController = require('../controllers/authController');

function createAuthRouter({
  authMiddleware = { requireFirebaseToken, requireAuth },
  controller = authController,
} = {}) {
  const router = express.Router();

  router.post('/login', authMiddleware.requireFirebaseToken, controller.login);
  router.get('/me', authMiddleware.requireAuth, controller.me);
  router.patch('/me', authMiddleware.requireAuth, controller.updateMe);

  return router;
}

module.exports = {
  createAuthRouter,
  default: createAuthRouter(),
};

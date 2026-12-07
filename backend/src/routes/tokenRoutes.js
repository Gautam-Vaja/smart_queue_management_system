const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { requireRole } = require('../middleware/requireRole');
const tokenController = require('../controllers/tokenController');

function createTokenRouter({
  authMiddleware = { requireAuth },
  controller = tokenController,
} = {}) {
  const router = express.Router();

  router.use(authMiddleware.requireAuth);

  router.post('/', controller.bookToken);
  router.get('/my', controller.myTokens);
  router.post('/verify-qr', requireRole('admin', 'staff'), controller.verifyQr);
  router.post('/checkin', requireRole('admin', 'staff'), controller.checkin);
  router.get('/:id', controller.getToken);
  router.patch('/:id/cancel', controller.cancelToken);
  router.patch('/:id/reschedule', controller.rescheduleToken);

  return router;
}

module.exports = {
  createTokenRouter,
  default: createTokenRouter(),
};

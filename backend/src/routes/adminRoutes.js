const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { requireRole } = require('../middleware/requireRole');
const adminController = require('../controllers/adminController');

function createAdminRouter({
  authMiddleware = { requireAuth },
  controller = adminController,
} = {}) {
  const router = express.Router();

  router.use(authMiddleware.requireAuth, requireRole('admin', 'staff'));

  router.get('/dashboard', controller.getDashboard);
  router.get('/queue/:serviceId', controller.getQueue);
  router.post('/queue/:serviceId/call-next', controller.callNext);
  router.patch('/tokens/:id/complete', controller.completeToken);
  router.patch('/tokens/:id/skip', controller.skipToken);

  router.get('/services', controller.listServices);
  router.post('/services', requireRole('admin'), controller.createService);
  router.put('/services/:id', requireRole('admin'), controller.updateService);
  router.delete('/services/:id', requireRole('admin'), controller.deleteService);

  router.get('/reports', controller.getReports);

  return router;
}

module.exports = {
  createAdminRouter,
  default: createAdminRouter(),
};

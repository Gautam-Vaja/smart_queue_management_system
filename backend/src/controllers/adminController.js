const defaultAdminService = require('../services/adminService');
const defaultQueueService = require('../services/queueService');

function createAdminController({
  adminService = defaultAdminService,
  queueService = defaultQueueService,
} = {}) {
  async function getDashboard(req, res, next) {
    try {
      const stats = await adminService.getDashboardStats({
        orgId: req.query.org_id ? Number(req.query.org_id) : null,
        date: req.query.date || undefined,
      });
      res.json({ success: true, data: stats });
    } catch (err) {
      next(err);
    }
  }

  async function getQueue(req, res, next) {
    try {
      const data = await adminService.getServiceQueue(
        Number(req.params.serviceId),
        { date: req.query.date || undefined }
      );
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  }

  async function callNext(req, res, next) {
    try {
      const data = await queueService.callNextToken(
        Number(req.params.serviceId),
        {
          counterId: req.body?.counter_id ? Number(req.body.counter_id) : null,
        }
      );
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  }

  async function completeToken(req, res, next) {
    try {
      const token = await queueService.completeToken(Number(req.params.id));
      res.json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  async function skipToken(req, res, next) {
    try {
      const token = await queueService.skipToken(Number(req.params.id), {
        status: req.body?.status || 'skipped',
      });
      res.json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  async function listServices(req, res, next) {
    try {
      const services = await adminService.listAllServices({
        orgId: req.query.org_id ? Number(req.query.org_id) : null,
      });
      res.json({ success: true, data: services });
    } catch (err) {
      next(err);
    }
  }

  async function createService(req, res, next) {
    try {
      const service = await adminService.createService(req.body);
      res.status(201).json({ success: true, data: service });
    } catch (err) {
      next(err);
    }
  }

  async function updateService(req, res, next) {
    try {
      const service = await adminService.updateService(
        Number(req.params.id),
        req.body
      );
      res.json({ success: true, data: service });
    } catch (err) {
      next(err);
    }
  }

  async function deleteService(req, res, next) {
    try {
      const result = await adminService.deleteService(Number(req.params.id));
      res.json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }

  async function getReports(req, res, next) {
    try {
      const report = await adminService.getReports({
        from: req.query.from || null,
        to: req.query.to || null,
        orgId: req.query.org_id ? Number(req.query.org_id) : null,
      });
      res.json({ success: true, data: report });
    } catch (err) {
      next(err);
    }
  }

  return {
    getDashboard,
    getQueue,
    callNext,
    completeToken,
    skipToken,
    listServices,
    createService,
    updateService,
    deleteService,
    getReports,
  };
}

module.exports = {
  createAdminController,
  ...createAdminController(),
};

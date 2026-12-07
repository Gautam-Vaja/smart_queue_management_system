const defaultQueueService = require('../services/queueService');

function createTokenController({ queueService = defaultQueueService } = {}) {
  async function bookToken(req, res, next) {
    try {
      const token = await queueService.bookToken({
        userId: req.user.id,
        serviceId: Number(req.body.service_id),
        scheduledSlot: req.body.scheduled_slot || null,
        date: req.body.date || undefined,
      });
      res.status(201).json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  async function myTokens(req, res, next) {
    try {
      const tokens = await queueService.getUserTokens(req.user.id, {
        filter: req.query.status || 'all',
      });
      res.json({ success: true, data: tokens });
    } catch (err) {
      next(err);
    }
  }

  async function getToken(req, res, next) {
    try {
      const token = await queueService.getTokenDetails(
        Number(req.params.id),
        req.user
      );
      res.json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  async function cancelToken(req, res, next) {
    try {
      const token = await queueService.cancelToken(
        Number(req.params.id),
        req.user
      );
      res.json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  async function rescheduleToken(req, res, next) {
    try {
      const token = await queueService.rescheduleToken(
        Number(req.params.id),
        req.user,
        {
          scheduledSlot: req.body.scheduled_slot || null,
          requeue: Boolean(req.body.requeue),
        }
      );
      res.json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  async function verifyQr(req, res, next) {
    try {
      const qrValue = req.body.qr_code_value || req.body.qr_value;
      const preview = await queueService.verifyQrForCheckin(qrValue);
      res.json({ success: true, data: preview });
    } catch (err) {
      next(err);
    }
  }

  async function checkin(req, res, next) {
    try {
      const qrValue = req.body.qr_code_value || req.body.qr_value;
      const token = await queueService.checkInByQr(qrValue, {
        counterId: req.body.counter_id ? Number(req.body.counter_id) : null,
      });
      res.json({ success: true, data: token });
    } catch (err) {
      next(err);
    }
  }

  return {
    bookToken,
    myTokens,
    getToken,
    cancelToken,
    rescheduleToken,
    verifyQr,
    checkin,
  };
}

module.exports = {
  createTokenController,
  ...createTokenController(),
};

const defaultAuthService = require('../services/authService');

function createAuthController({ authService = defaultAuthService } = {}) {
  async function login(req, res, next) {
    try {
      const user = await authService.loginOrRegister(req.firebaseUser, req.body);
      res.json({ success: true, data: user });
    } catch (err) {
      next(err);
    }
  }

  async function me(req, res, next) {
    try {
      const user = await authService.getProfile(req.user.id);
      res.json({ success: true, data: user });
    } catch (err) {
      next(err);
    }
  }

  async function updateMe(req, res, next) {
    try {
      const user = await authService.updateProfile(req.user.id, req.body);
      res.json({ success: true, data: user });
    } catch (err) {
      next(err);
    }
  }

  return { login, me, updateMe };
}

module.exports = {
  createAuthController,
  ...createAuthController(),
};

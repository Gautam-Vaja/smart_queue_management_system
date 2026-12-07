const defaultOrgService = require('../services/orgService');

function createOrgController({ orgService = defaultOrgService } = {}) {
  async function listOrganizations(req, res, next) {
    try {
      const { search, type, lat, lng } = req.query;
      const orgs = await orgService.listOrganizations({
        search,
        type,
        lat,
        lng,
      });
      res.json({ success: true, data: orgs });
    } catch (err) {
      next(err);
    }
  }

  async function getOrganization(req, res, next) {
    try {
      const org = await orgService.getOrganizationById(Number(req.params.id));
      res.json({ success: true, data: org });
    } catch (err) {
      next(err);
    }
  }

  async function listServices(req, res, next) {
    try {
      const services = await orgService.listServicesByOrg(
        Number(req.params.id),
        { date: req.query.date }
      );
      res.json({ success: true, data: services });
    } catch (err) {
      next(err);
    }
  }

  return { listOrganizations, getOrganization, listServices };
}

module.exports = {
  createOrgController,
  ...createOrgController(),
};

const express = require('express');
const orgController = require('../controllers/orgController');

function createOrgRouter({ controller = orgController } = {}) {
  const router = express.Router();

  router.get('/', controller.listOrganizations);
  router.get('/:id', controller.getOrganization);
  router.get('/:id/services', controller.listServices);

  return router;
}

module.exports = {
  createOrgRouter,
  default: createOrgRouter(),
};

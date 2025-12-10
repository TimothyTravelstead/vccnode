const routes = require('./identity.routes');
const service = require('./identity.service');

module.exports = {
  routes,
  service,
  LOGGED_ON: service.LOGGED_ON
};

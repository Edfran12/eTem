const { handleRequest } = require('../functions/server');

module.exports = async (req, res) => {
  return handleRequest(req, res);
};

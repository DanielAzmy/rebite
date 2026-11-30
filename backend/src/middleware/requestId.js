const { randomUUID } = require("crypto");
module.exports = (req, res, next) => { req.id = `req_${randomUUID()}`; res.setHeader("X-Request-Id", req.id); next(); };

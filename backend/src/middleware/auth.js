const jwt = require("jsonwebtoken");
const { tables } = require("../store");
const ACCESS_SECRET = process.env.JWT_ACCESS_SECRET || "dev_access_secret_change_me";
function signAccess(user) {
  return jwt.sign({ sub: user.id, role: user.role, version: user.token_version || 0 }, ACCESS_SECRET, { expiresIn: process.env.ACCESS_TOKEN_TTL || "15m" });
}
function auth(req, res, next) {
  const token = (req.headers.authorization || "").replace(/^Bearer\s+/i, "");
  if (!token) return res.status(401).json({ error: { code: "unauthorized", message: "Authentication required", request_id: req.id } });
  try {
    const payload = jwt.verify(token, ACCESS_SECRET);
    const user = tables.users.get(payload.sub);
    if (!user || (payload.version || 0) !== (user.token_version || 0) || ["suspended", "rejected"].includes(user.status)) return res.status(401).json({ error: { code: "invalid_session", message: "Session is not valid", request_id: req.id } });
    req.user = user; next();
  } catch { return res.status(401).json({ error: { code: "invalid_session", message: "Invalid or expired access token", request_id: req.id } }); }
}
function allow(...roles) {
  return (req, res, next) => roles.includes(req.user.role) && req.user.status === "active" ? next() :
    res.status(403).json({ error: { code: "forbidden", message: "Insufficient permissions", request_id: req.id } });
}
module.exports = { auth, allow, signAccess };

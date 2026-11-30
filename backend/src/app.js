const express = require("express");
const cors = require("cors");
const helmet = require("helmet");
const rateLimit = require("express-rate-limit");
const apiRouter = require("./routes");
const swaggerUi = require("swagger-ui-express");
const YAML = require("yaml");
const fs = require("node:fs");
const path = require("path");
const openapi = YAML.parse(fs.readFileSync(path.join(__dirname, "../rebite-openapi.yaml"), "utf8"));
const { notFound, errorHandler } = require("./middleware/errors");

const app = express();
// Enable only behind a trusted reverse proxy (Caddy or Render).
if (process.env.TRUST_PROXY === "1") app.set("trust proxy", 1);
// Swagger uses the host serving the documentation, including cloud HTTPS.
openapi.servers = [{ url: "/api/v1" }];
app.use(require("./middleware/requestId"));
app.use(helmet({ contentSecurityPolicy: { directives: { "upgrade-insecure-requests": null } } }));
app.use(cors({ origin: (process.env.CORS_ORIGIN || "http://localhost:3000").split(",")}));
app.use(express.json({ limit: "1mb" }));
app.use(express.urlencoded({ extended: true }));
app.use("/api/v1/auth", rateLimit({ windowMs: 15 * 60 * 1000, limit: 100, standardHeaders: true, legacyHeaders: false }));
app.use("/docs", swaggerUi.serve, swaggerUi.setup(openapi));
app.get("/health", (_req, res) => res.json({ status: "ok", service: "rebite-api" }));
app.get("/openapi.json", (_req, res) => res.json(openapi));
app.get("/", (_req, res) => res.redirect("/docs"));
app.use(require('./store').cloudMiddleware);
app.use((req, res, next) => {
  if (require('./store').cloud) return next();
  if (!["GET", "HEAD", "OPTIONS"].includes(req.method)) {
    const end = res.end;
    res.end = function (...args) {
      res.end = end;
      require("./store").save();
      return end.apply(this, args);
    };
  }
  next();
});
app.use("/api/v1", apiRouter);
app.use(notFound);
app.use(errorHandler);
module.exports = app;

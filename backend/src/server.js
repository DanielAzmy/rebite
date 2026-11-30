const path = require('node:path');
process.chdir(path.join(__dirname, '..'));
require('dotenv').config();
for (const key of ['JWT_ACCESS_SECRET', 'JWT_REFRESH_SECRET']) {
  if (!process.env[key] || process.env[key].length < 32 || process.env[key].startsWith('replace_')) throw new Error(`${key} must be a random secret; run npm run setup`);
}
const app = require('./app');
const port = Number(process.env.PORT || 4000);
const host = process.env.HOST || '127.0.0.1';
require('./store').initialize().then(() => {
  const server = app.listen(port, host, () => console.log(`ReBite API listening on port ${port}`));
  server.on('error', error => { console.error(error.message); process.exit(1); });
  for (const signal of ['SIGTERM', 'SIGINT']) process.on(signal, () => server.close(() => process.exit(0)));
}).catch(error => { console.error(error.message); process.exitCode = 1; });

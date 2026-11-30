const fs = require('node:fs');
const path = require('node:path');
const { randomBytes } = require('node:crypto');
const root = path.join(__dirname, '..');
const env = path.join(root, '.env');
if (!fs.existsSync(env)) {
  let contents = fs.readFileSync(path.join(root, '.env.example'), 'utf8');
  contents = contents.replace('replace_with_a_long_random_secret', randomBytes(48).toString('hex')).replace('replace_with_another_long_random_secret', randomBytes(48).toString('hex'));
  fs.writeFileSync(env, contents, { mode: 0o600 });
  console.log('Created .env with random local secrets.');
} else console.log('Existing .env preserved.');

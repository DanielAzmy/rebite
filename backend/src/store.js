// Single-process local repository. Commit each successful mutation before responding.
const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');
const cloud = process.env.STORAGE_BACKEND === 'supabase';
const filename = cloud ? ':memory:' : process.env.DATABASE_PATH || path.join(__dirname, '../data/rebite.sqlite');
if (filename !== ':memory:') fs.mkdirSync(path.dirname(filename), { recursive: true });
const db = new DatabaseSync(filename);
db.exec('PRAGMA journal_mode=WAL; CREATE TABLE IF NOT EXISTS records (collection TEXT NOT NULL, key TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY(collection,key))');
const tables = Object.fromEntries(['users','refreshTokens','uploads','offers','favorites','orders','payments','complaints','notifications','challenges','idempotency','reviews'].map(name => [name, new Map()]));
for (const row of db.prepare('SELECT * FROM records').all()) {
  if (tables[row.collection]) tables[row.collection].set(row.key, JSON.parse(row.value));
}
function save() {
  if (cloud) return saveCloud();
  db.exec('BEGIN IMMEDIATE');
  try {
    db.exec('DELETE FROM records');
    const insert = db.prepare('INSERT INTO records VALUES (?,?,?)');
    for (const [name, rows] of Object.entries(tables)) for (const [key, value] of rows) insert.run(name, key, JSON.stringify(value));
    db.exec('COMMIT');
  } catch (error) { db.exec('ROLLBACK'); throw error; }
}
function id(prefix) { return `${prefix}_${require('node:crypto').randomUUID().replaceAll('-', '')}`; }
function values(name) { return [...tables[name].values()]; }
let revision;
function snapshot() { return Object.fromEntries(Object.entries(tables).map(([name, rows]) => [name, [...rows.entries()]])); }
function restore(data) {
  for (const [name, rows] of Object.entries(tables)) {
    rows.clear();
    for (const [key, value] of data[name] || []) rows.set(key, value);
  }
}
async function initialize() {
  if (!cloud) return;
  const { cloudRequest } = require('./cloud');
  const response = await cloudRequest('/rest/v1/rebite_state?id=eq.1&select=revision,payload');
  const rows = await response.json();
  if (rows.length !== 1) throw new Error('Run the Supabase migration before starting the API');
  restore(rows[0].payload);
  revision = rows[0].revision;
}
async function saveCloud() {
  const { cloudRequest } = require('./cloud');
  const response = await cloudRequest('/rest/v1/rpc/rebite_save', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ expected_revision: revision, new_payload: snapshot() }),
  });
  revision = await response.json();
}

// Serialize requests because route handlers use a shared in-memory repository.
// The database revision check also prevents two deployment instances overwriting each other.
let queue = Promise.resolve();
function cloudMiddleware(req, res, next) {
  if (!cloud) return next();
  const previous = queue;
  let release;
  queue = new Promise(resolve => { release = resolve; });
  previous.then(async () => {
    try {
      await initialize();
    } catch {
      res.status(503).json({ error: { code: 'storage_unavailable', message: 'Please try again shortly' } });
      release();
      return;
    }
    if (['GET', 'HEAD', 'OPTIONS'].includes(req.method)) {
      let released = false;
      const done = () => { if (!released) { released = true; release(); } };
      res.once('finish', done); res.once('close', done);
      return next();
    }
    const before = snapshot();
    // Deep copy: route handlers mutate existing objects.
    const rollback = JSON.parse(JSON.stringify(before));
    const end = res.end;
    let ending = false;
    res.end = function (...args) {
      if (ending) return res;
      ending = true;
      (async () => {
        try {
          await saveCloud();
          end.apply(res, args);
        } catch {
          restore(rollback);
          // The next request reloads after ambiguous failures or a competing deployment.
          res.statusCode = 503;
          res.removeHeader('Content-Length'); res.removeHeader('ETag');
          res.setHeader('Content-Type', 'application/json');
          end.call(res, JSON.stringify({ error: { code: 'storage_unavailable', message: 'Could not confirm save. Please refresh and try again.' } }));
        } finally { release(); }
      })();
      return res;
    };
    next();
  });
}
module.exports = { tables, id, values, save, db, initialize, cloud, cloudMiddleware };

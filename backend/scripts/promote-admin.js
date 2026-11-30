// Offline maintenance only: stop the API first; its store is a memory snapshot.
if (process.env.API_STOPPED !== 'yes') throw new Error('Stop the API and set API_STOPPED=yes before promoting an account.');
const email = process.argv[2]?.trim().toLowerCase();
if (!email) throw new Error('Usage: node scripts/promote-admin.js EMAIL');
const { values, save, db, initialize } = require('../src/store');
(async () => { try {
  await initialize();
  const user = values('users').find(user => user.email === email);
  if (!user) throw new Error('Register this account in the app first.');
  user.role = 'admin';
  user.status = 'active';
  await save();
  console.log('Account promoted. Restart the API and sign in again.');
} finally { db.close(); } })().catch(error => { console.error(error.message); process.exitCode = 1; });

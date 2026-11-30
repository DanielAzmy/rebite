// Server-only Supabase access. Never expose the secret key to Flutter.
async function cloudRequest(endpoint, options = {}) {
  const base = process.env.SUPABASE_URL;
  const key = process.env.SUPABASE_SECRET_KEY;
  if (!base?.startsWith('https://') || !key) throw new Error('Cloud storage credentials are missing');
  const response = await fetch(`${base.replace(/\/$/, '')}${endpoint}`, {
    ...options,
    headers: { apikey: key, ...(key.startsWith('sb_secret_') ? {} : { Authorization: `Bearer ${key}` }), ...options.headers },
    signal: AbortSignal.timeout(30000),
  });
  if (!response.ok) {
    // Do not log response bodies: they can contain account or storage data.
    throw new Error(`Cloud storage request failed (${response.status})`);
  }
  return response;
}
module.exports = { cloudRequest };

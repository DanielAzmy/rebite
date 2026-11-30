process.env.STORAGE_BACKEND = 'supabase';
process.env.SUPABASE_URL = 'https://test.supabase.co';
process.env.SUPABASE_SECRET_KEY = 'sb_secret_test';
const {test, after} = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
let remote = {revision:0,payload:{}}, rejectSave = false;
const files = new Map();
const originalFetch = global.fetch;
global.fetch = async (url, options) => {
  assert.equal(options.headers.apikey,'sb_secret_test');
  assert.equal(options.headers.Authorization,undefined);
  if (url.includes('/rest/v1/rebite_state')) return Response.json([remote]);
  if (url.endsWith('/rpc/rebite_save')) {
    const body=JSON.parse(options.body);
    if(rejectSave || body.expected_revision!==remote.revision) return new Response('',{status:409});
    remote={revision:remote.revision+1,payload:body.new_payload};
    return Response.json(remote.revision);
  }
  const key=url.split('/').pop();
  if(options.method==='POST') { files.set(key,Buffer.from(options.body)); return Response.json({}); }
  return new Response(files.get(key));
};
const app=require('../src/app');
const store=require('../src/store');
const {signAccess}=require('../src/middleware/auth');
after(()=>{global.fetch=originalFetch;store.db.close();});
test('cloud state survives reload and rejects unconfirmed writes',async()=>{
  await store.initialize();
  const body={full_name:'Cloud Customer',email:'cloud@test.local',phone:'123456789',password:'CloudTest!2026',role:'customer',city_id:'cairo',accepted_terms_version:'v1'};
  const registered=await request(app).post('/api/v1/auth/register').send(body);
  assert.equal(registered.status,201);
  store.tables.users.clear();
  await store.initialize();
  assert.equal(store.values('users')[0].email,body.email);
  rejectSave=true;
  const failed=await request(app).post('/api/v1/auth/register').send({...body,email:'other@test.local',phone:'234567890'});
  assert.equal(failed.status,503);
  assert.equal(store.values('users').length,1);
  rejectSave=false;
  assert.equal((await request(app).post('/api/v1/auth/login').send({email:body.email,password:body.password})).status,200);
});
test('private cloud meal photos survive reload and require authentication',async()=>{
  await store.initialize();
  const provider={id:'cloud_provider',role:'provider',status:'active'};
  store.tables.users.set(provider.id,provider);
  await store.save();
  const token=signAccess(provider);
  const png=Buffer.from([137,80,78,71,13,10,26,10]);
  const uploaded=await request(app).post('/api/v1/media').set('Authorization',`Bearer ${token}`).attach('file',png,{filename:'photo.png',contentType:'image/png'});
  assert.equal(uploaded.status,201);
  await store.initialize();
  const file=store.tables.uploads.get(uploaded.body.file_id);
  assert.ok(file.storage_key);
  assert.equal(file.path,undefined);
  assert.equal((await request(app).get(uploaded.body.url)).status,401);
  const downloaded=await request(app).get(uploaded.body.url).set('Authorization',`Bearer ${token}`);
  assert.equal(downloaded.status,200);
  assert.deepEqual(downloaded.body,png);
});

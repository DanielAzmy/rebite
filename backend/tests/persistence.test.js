const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
test('SQLite data survives a separate process restart', () => {
 const dir = fs.mkdtempSync(path.join(os.tmpdir(),'rebite-test-'));
 const env = {...process.env,DATABASE_PATH:path.join(dir,'test.sqlite')};
 const cwd = path.join(__dirname,'..');
 try {
  execFileSync(process.execPath,['-e',"const s=require('./src/store');s.tables.users.set('test',{id:'test',full_name:'Persistent'});s.save();s.db.close()"],{cwd,env});
  const result = execFileSync(process.execPath,['-e',"const s=require('./src/store');process.stdout.write(s.tables.users.get('test').full_name);s.db.close()"],{cwd,env,encoding:'utf8'});
  assert.equal(result,'Persistent');
 } finally { fs.rmSync(dir,{recursive:true,force:true}); }
});

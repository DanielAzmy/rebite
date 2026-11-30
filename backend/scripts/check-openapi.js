const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const YAML = require('yaml');
const spec = YAML.parse(fs.readFileSync(path.join(__dirname,'../rebite-openapi.yaml'),'utf8'));
assert.match(spec.openapi,/^3\./);
assert.ok(spec.paths && spec.components);
let count = 0;
function walk(value) {
 if (!value || typeof value !== 'object') return;
 if (value.$ref && value.$ref.startsWith('#/')) {
  let target = spec;
  for (const key of value.$ref.slice(2).split('/')) target = target?.[key.replaceAll('~1','/').replaceAll('~0','~')];
  assert.ok(target,`Unresolved reference: ${value.$ref}`);
 }
 for (const child of Object.values(value)) walk(child);
}
walk(spec);
for (const entry of Object.values(spec.paths)) for (const method of ['get','post','put','patch','delete']) if(entry[method]) {assert.ok(entry[method].responses);count++;}
console.log(`OpenAPI parsed: ${count} operations; local references resolve. This is not full schema-conformance validation.`);

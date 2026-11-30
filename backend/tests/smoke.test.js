const test = require("node:test");
const assert = require("node:assert/strict");
process.env.DATABASE_PATH = ":memory:";
const app = require("../src/app");
const http = require("http");
test("health endpoint responds", async () => {
  const server = http.createServer(app);
  await new Promise(resolve => server.listen(0, resolve));
  const { port } = server.address();
  const response = await fetch(`http://127.0.0.1:${port}/health`);
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.status, "ok");
  await new Promise(resolve => server.close(resolve));
});

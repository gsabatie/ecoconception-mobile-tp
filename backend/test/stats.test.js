import assert from 'node:assert/strict';
import { request } from 'node:http';
import { after, before, test } from 'node:test';
import { createApp } from '../src/server.js';
import { gunzipSync } from 'node:zlib';

process.env.NODE_ENV = 'test';

let server;
let port;

before(async () => {
  server = createApp().listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  port = server.address().port;
});

after(() => server.close());

// Requête HTTP brute : le corps est renvoyé tel que reçu (sans décompression).
function call(method, path, headers = {}) {
  return new Promise((resolve, reject) => {
    const req = request({ port, method, path, headers }, (res) => {
      const chunks = [];
      res.on('data', (chunk) => chunks.push(chunk));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body: Buffer.concat(chunks) }));
    });
    req.on('error', reject);
    req.end();
  });
}

async function stats() {
  return JSON.parse((await call('GET', '/stats')).body);
}

test('GET /tasks compte au moins les octets du corps reçu', async () => {
  await call('POST', '/stats/reset');
  const response = await call('GET', '/tasks', { 'Accept-Encoding': 'identity' });
  assert.equal(response.status, 200);
  const after = await stats();
  assert.equal(after.requests, 1);
  assert.ok(after.bytesSent >= response.body.length, `${after.bytesSent} < ${response.body.length}`);
  assert.equal(after.byRoute['GET /tasks'].requests, 1);
});

test('avec gzip, le compteur voit les octets compressés', async () => {
  await call('POST', '/stats/reset');
  const response = await call('GET', '/tasks', { 'Accept-Encoding': 'gzip' });
  assert.equal(response.headers['content-encoding'], 'gzip');
  const decompressed = gunzipSync(response.body).length;
  const after = await stats();
  assert.ok(after.bytesSent >= response.body.length, `${after.bytesSent} < ${response.body.length}`);
  assert.ok(after.bytesSent < decompressed, `${after.bytesSent} >= ${decompressed}`);
});

test('une revalidation avec le bon ETag renvoie 304 et est comptée comme telle', async () => {
  const first = await call('GET', '/tasks');
  assert.equal(first.headers['cache-control'], 'no-cache');
  assert.ok(first.headers.etag);
  await call('POST', '/stats/reset');
  const second = await call('GET', '/tasks', { 'If-None-Match': first.headers.etag });
  assert.equal(second.status, 304);
  assert.equal(second.body.length, 0);
  const route = (await stats()).byRoute['GET /tasks'];
  assert.equal(route.notModified, 1);
  assert.ok(route.bytesSent < 1024, `${route.bytesSent} octets pour une 304`);
});

test('les routes /stats ne sont pas comptées', async () => {
  await call('POST', '/stats/reset');
  await stats();
  await stats();
  assert.equal((await stats()).requests, 0);
});

test('un id inconnu renvoie une 404 JSON', async () => {
  const response = await call('GET', '/tasks/9999');
  assert.equal(response.status, 404);
  assert.deepEqual(JSON.parse(response.body), { error: 'not_found' });
});

test('la liste paginée s\'arrête sur la dernière page', async () => {
  const first = JSON.parse((await call('GET', '/bff/task-list')).body);
  assert.equal(first.items.length, 20);
  assert.equal(first.items[0].id, 1);
  assert.equal(first.nextPage, 2);
  const last = JSON.parse((await call('GET', '/bff/task-list?page=6&size=20')).body);
  assert.equal(last.items.at(-1).id, 120);
  assert.equal(last.nextPage, null);
  const beyond = JSON.parse((await call('GET', '/bff/task-list?page=7')).body);
  assert.deepEqual(beyond, { items: [], nextPage: null });
});

import assert from 'node:assert/strict';
import { request } from 'node:http';
import { after, before, test } from 'node:test';
import sharp from 'sharp';
import { ensureImages } from '../src/images.js';
import { createApp } from '../src/server.js';

process.env.NODE_ENV = 'test';

let server;

before(async () => {
  await ensureImages();
  server = createApp().listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
}, { timeout: 120_000 });

after(() => server.close());

function get(path) {
  return new Promise((resolve, reject) => {
    request({ port: server.address().port, path }, (res) => {
      const chunks = [];
      res.on('data', (chunk) => chunks.push(chunk));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body: Buffer.concat(chunks) }));
    }).on('error', reject).end();
  });
}

test('une vignette WebP a la largeur demandée', async () => {
  const response = await get('/images/1?w=160&format=webp');
  assert.equal(response.headers['content-type'], 'image/webp');
  assert.equal((await sharp(response.body).metadata()).width, 160);
});

test('la largeur est bornée entre 64 et 2048 px', async () => {
  const tiny = await get('/images/1?w=10&format=webp');
  assert.equal((await sharp(tiny.body).metadata()).width, 64);
  const huge = await get('/images/1?w=5000');
  assert.equal((await sharp(huge.body).metadata()).width, 2048);
});

test('sans paramètre, l\'original JPEG est servi', async () => {
  const response = await get('/images/1');
  const meta = await sharp(response.body).metadata();
  assert.equal(meta.format, 'jpeg');
  assert.equal(meta.width, 2400);
});

test('un id d\'image inconnu renvoie 404', async () => {
  assert.equal((await get('/images/999?w=160&format=webp')).status, 404);
});

import express from 'express';
import { pathToFileURL } from 'node:url';
import { TASKS, findTask, findUser } from './data.js';
import { ensureImages, originalImage } from './images.js';
import { createStats } from './stats.js';

export function createApp() {
  const app = express();
  const stats = createStats();

  // Étape 0 : aucun ETag, aucun Cache-Control, aucune compression.
  app.set('etag', false);

  app.use(stats.middleware);
  app.use(express.json());

  app.use((req, res, next) => {
    res.on('finish', () => {
      if (!req.path.startsWith('/stats') && process.env.NODE_ENV !== 'test') {
        console.log(`${req.method} ${req.originalUrl} → ${res.statusCode}`);
      }
    });
    next();
  });

  const notFound = (res) => res.status(404).json({ error: 'not_found' });

  app.get('/tasks', (req, res) => {
    res.json(TASKS);
  });

  app.get('/tasks/:id', (req, res) => {
    const task = findTask(Number(req.params.id));
    if (!task) return notFound(res);
    res.json(task);
  });

  app.get('/users/:id', (req, res) => {
    const user = findUser(Number(req.params.id));
    if (!user) return notFound(res);
    res.json(user);
  });

  app.get('/images/:id', (req, res) => {
    const image = originalImage(Number(req.params.id));
    if (!image) return notFound(res);
    res.type('jpeg').send(image);
  });

  app.post('/analytics', (req, res) => {
    res.status(204).end();
  });

  app.get('/stats', (req, res) => {
    res.json(stats.snapshot());
  });

  app.post('/stats/reset', (req, res) => {
    stats.reset();
    res.status(204).end();
  });

  app.use((req, res) => notFound(res));

  return app;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const port = Number(process.env.PORT ?? 3000);
  await ensureImages();
  createApp().listen(port, '0.0.0.0', () => {
    console.log(`Backend du TP sur http://localhost:${port} (émulateur Android : http://10.0.2.2:${port})`);
  });
}

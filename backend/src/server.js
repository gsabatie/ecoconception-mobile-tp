import compression from 'compression';
import express from 'express';
import { pathToFileURL } from 'node:url';
import { TASKS, findTask, findUser } from './data.js';
import { ensureImages, originalImage } from './images.js';
import { createStats } from './stats.js';

export function createApp() {
  const app = express();
  const stats = createStats();

  // Étape 4 : ETag fort calculé sur le corps ; Express répond 304 si If-None-Match correspond.
  app.set('etag', 'strong');

  // Le compteur passe avant la compression : il voit les octets compressés.
  app.use(stats.middleware);
  // Étape 2 : gzip ou Brotli selon l'en-tête Accept-Encoding du client (JSON, pas les JPEG).
  app.use(compression());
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

  // Étape 1 : les réponses sont réutilisables par le client pendant max-age secondes.
  const DATA_MAX_AGE = 60;
  const IMAGE_MAX_AGE = 86_400;
  const cacheFor = (seconds) => (req, res, next) => {
    res.set('Cache-Control', `max-age=${seconds}`);
    next();
  };
  // Étape 4 : la liste change souvent. Le client la garde mais doit la revalider (ETag) à chaque usage.
  const revalidate = (req, res, next) => {
    res.set('Cache-Control', 'no-cache');
    next();
  };

  app.get('/tasks', revalidate, (req, res) => {
    res.json(TASKS);
  });

  // Étape 5 : BFF. Une route taillée pour l'écran liste, qui agrège le nom de l'auteur côté serveur :
  // l'app ne fait plus un appel /users par cellule.
  // Étape 6 : seulement les champs affichés par la cellule (la description reste sur /tasks/:id).
  const TASK_LIST = TASKS.map(({ id, title, status, authorId, imageId }) => ({
    id,
    title,
    status,
    authorName: findUser(authorId).name,
    imageId,
  }));
  app.get('/bff/task-list', revalidate, (req, res) => {
    res.json(TASK_LIST);
  });

  app.get('/tasks/:id', cacheFor(DATA_MAX_AGE), (req, res) => {
    const task = findTask(Number(req.params.id));
    if (!task) return notFound(res);
    res.json(task);
  });

  app.get('/users/:id', cacheFor(DATA_MAX_AGE), (req, res) => {
    const user = findUser(Number(req.params.id));
    if (!user) return notFound(res);
    res.json(user);
  });

  app.get('/images/:id', cacheFor(IMAGE_MAX_AGE), (req, res) => {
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

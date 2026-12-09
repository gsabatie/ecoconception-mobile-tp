import compression from 'compression';
import express from 'express';
import { pathToFileURL } from 'node:url';
import { TASKS, findTask } from './data.js';
import { createStats } from './stats.js';

export function createApp() {
  const app = express();
  const stats = createStats();

  // Étape 3 : ETag fort calculé sur le corps ; Express répond 304 si If-None-Match correspond.
  app.set('etag', 'strong');

  // Le compteur passe avant la compression : il voit les octets réellement envoyés.
  app.use(stats.middleware);
  // Étape 2 : gzip ou Brotli selon l'en-tête Accept-Encoding du client.
  app.use(compression());

  app.use((req, res, next) => {
    res.on('finish', () => {
      if (!req.path.startsWith('/stats') && process.env.NODE_ENV !== 'test') {
        console.log(`${req.method} ${req.originalUrl} → ${res.statusCode}`);
      }
    });
    next();
  });

  const notFound = (res) => res.status(404).json({ error: 'not_found' });

  // Étape 1 : le client peut réutiliser ces réponses pendant 20 minutes sans rappeler le serveur.
  // Étape 3 : MAX_AGE=10 npm start raccourcit cette durée pour voir les revalidations (304) sans attendre.
  const maxAge = Number(process.env.MAX_AGE ?? 1200);
  const cache20min = (req, res, next) => {
    res.set('Cache-Control', `max-age=${maxAge}`);
    next();
  };

  app.get('/tasks', cache20min, (req, res) => {
    res.json(TASKS);
  });

  app.get('/tasks/:id', cache20min, (req, res) => {
    const task = findTask(Number(req.params.id));
    if (!task) return notFound(res);
    res.json(task);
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
  createApp().listen(port, '0.0.0.0', () => {
    console.log(`Backend du TP sur http://localhost:${port} (émulateur Android : http://10.0.2.2:${port})`);
  });
}

// Compteur des octets réellement envoyés par le serveur (en-têtes + corps, après compression).
// Le middleware doit être enregistré AVANT toute compression : la compression enveloppe
// res.write/res.end après lui et lui transmet donc les octets compressés.

function chunkLength(chunk, encoding) {
  if (chunk === undefined || chunk === null || typeof chunk === 'function') return 0;
  if (Buffer.isBuffer(chunk) || chunk instanceof Uint8Array) return chunk.length;
  return Buffer.byteLength(String(chunk), typeof encoding === 'string' ? encoding : 'utf8');
}

function headerLength(res) {
  // res._header contient la ligne de statut et les en-têtes tels qu'écrits sur le socket.
  if (typeof res._header === 'string') return Buffer.byteLength(res._header);
  let length = `HTTP/1.1 ${res.statusCode} ${res.statusMessage ?? ''}\r\n`.length + 2;
  for (const [name, value] of Object.entries(res.getHeaders())) {
    length += Buffer.byteLength(`${name}: ${value}\r\n`);
  }
  return length;
}

export function createStats() {
  let requests = 0;
  let bytesSent = 0;
  let byRoute = {};

  function middleware(req, res, next) {
    if (req.path === '/stats' || req.path.startsWith('/stats/')) return next();

    let bodyBytes = 0;
    const write = res.write;
    const end = res.end;
    res.write = function (chunk, encoding, callback) {
      bodyBytes += chunkLength(chunk, encoding);
      return write.call(this, chunk, encoding, callback);
    };
    res.end = function (chunk, encoding, callback) {
      bodyBytes += chunkLength(chunk, encoding);
      return end.call(this, chunk, encoding, callback);
    };

    res.on('finish', () => {
      const bytes = bodyBytes + headerLength(res);
      const route = req.route ? `${req.method} ${req.baseUrl}${req.route.path}` : `${req.method} (non trouvée)`;
      requests += 1;
      bytesSent += bytes;
      const entry = (byRoute[route] ??= { requests: 0, bytesSent: 0, notModified: 0 });
      entry.requests += 1;
      entry.bytesSent += bytes;
      if (res.statusCode === 304) entry.notModified += 1;
    });
    next();
  }

  return {
    middleware,
    snapshot: () => ({ requests, bytesSent, byRoute }),
    reset: () => {
      requests = 0;
      bytesSent = 0;
      byRoute = {};
    },
  };
}

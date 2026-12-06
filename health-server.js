// Alicia-VPS — minimal health endpoint untuk Railway (HTTP)
const http = require('http');
const os = require('os');

const port = parseInt(process.env.PORT || '8080', 10);
const started = Date.now();

function payload() {
  return {
    status: 'ok',
    service: 'Alicia-VPS',
    ssh: 22,
    host: process.env.SERVER_HOSTNAME || os.hostname(),
    node: process.version,
    uptime_s: Math.floor((Date.now() - started) / 1000),
    ts: new Date().toISOString(),
  };
}

const server = http.createServer((req, res) => {
  const path = (req.url || '/').split('?')[0];
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405, { Allow: 'GET, HEAD' });
    return res.end();
  }
  if (path === '/health' || path === '/' || path === '/status') {
    const body = JSON.stringify(payload());
    res.writeHead(200, {
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store',
      'Content-Length': Buffer.byteLength(body),
    });
    return res.end(req.method === 'HEAD' ? undefined : body);
  }
  res.writeHead(404, { 'Content-Type': 'text/plain' });
  res.end('not found');
});

server.listen(port, '0.0.0.0', () => {
  console.log(`[Alicia-VPS] health HTTP on :${port}`);
});

for (const sig of ['SIGTERM', 'SIGINT']) {
  process.on(sig, () => server.close(() => process.exit(0)));
}

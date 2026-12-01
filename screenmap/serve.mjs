// Serve this folder on http://localhost:8766/ so the check page can save marks.
// A page opened as a local file in some viewers has no storage: marks are lost on reload.
// Usage: node screenmap/serve.mjs   (Node 22, no packages). Read-only, this computer only.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, normalize, sep } from 'node:path';

const PORT = 8766;
const dir = import.meta.dirname;
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.md': 'text/plain; charset=utf-8',
  '.mjs': 'text/plain; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
};

createServer(async (req, res) => {
  try {
    let path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    if (path === '/') path = '/flow-check-plan.html';
    const file = normalize(join(dir, path));
    if (req.method !== 'GET' || !file.startsWith(dir + sep)) throw new Error('no');
    const data = await readFile(file);
    res.writeHead(200, {
      'Content-Type': TYPES[extname(file)] || 'application/octet-stream',
      'Cache-Control': 'no-store',
    });
    res.end(data);
  } catch {
    res.writeHead(404);
    res.end('Not found');
  }
}).listen(PORT, '127.0.0.1', () => console.log(`http://localhost:${PORT}/`));

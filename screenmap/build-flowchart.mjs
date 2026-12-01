// Build flowchart.html from flowchart.md (same folder).
// The diagrams become static SVG, so the page works in a viewer with no scripts.
// Mermaid needs a browser to draw. So this script works in two steps:
//   1. node screenmap/build-flowchart.mjs      (it starts a local page and waits)
//   2. open http://localhost:8765/ in a browser (the page draws the diagrams and sends them back)
// The script then writes flowchart.html and stops. Node 22, no packages.
// The page loads Mermaid 10.9.1 from cdn.jsdelivr.net, so step 2 needs the internet.
import { readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { join } from 'node:path';

const PORT = 8765;
const MERMAID = 'https://cdn.jsdelivr.net/npm/mermaid@10.9.1/dist/mermaid.min.js';
const dir = import.meta.dirname;
const lines = readFileSync(join(dir, 'flowchart.md'), 'utf8').split(/\r?\n/);

function esc(s) {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function inline(text) {
  return esc(text)
    .replace(/`([^`]+)`/g, '<code>$1</code>')
    .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
}

function splitRow(line) {
  return line.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map((c) => c.trim());
}

function renderTable(rows) {
  const header = rows[0];
  const body = rows.slice(1).filter((r) => !r.every((c) => /^:?-{3,}:?$/.test(c)));
  const statusCol = header.indexOf('Status');
  const head = '<tr>' + header.map((h) => `<th>${inline(h)}</th>`).join('') + '</tr>';
  const trs = body.map((cells) => {
    const isNew = statusCol >= 0 && cells[statusCol] === 'NEW';
    return `<tr class="${isNew ? 'n' : ''}">` + cells.map((c) => `<td>${inline(c)}</td>`).join('') + '</tr>';
  });
  return `<div class="tw"><table><thead>${head}</thead><tbody>${trs.join('')}</tbody></table></div>`;
}

// Build the body. Each Mermaid block becomes a placeholder <!--DIA n-->.
const out = [];
const diagrams = [];
let i = 0;
while (i < lines.length) {
  const line = lines[i];

  if (line.trim() === '') {
    i++;
    continue;
  }

  if (line.startsWith('```')) {
    const lang = line.slice(3).trim();
    const code = [];
    i++;
    while (i < lines.length && !lines[i].startsWith('```')) {
      code.push(lines[i]);
      i++;
    }
    i++;
    if (lang === 'mermaid') {
      out.push(`<div class="dia"><!--DIA ${diagrams.length}--></div>`);
      diagrams.push(code.join('\n'));
    } else {
      out.push(`<pre>${esc(code.join('\n'))}</pre>`);
    }
    continue;
  }

  const h = line.match(/^(#{1,6})\s+(.*)$/);
  if (h) {
    out.push(`<h${h[1].length}>${inline(h[2])}</h${h[1].length}>`);
    i++;
    continue;
  }

  if (line.startsWith('|')) {
    const rows = [];
    while (i < lines.length && lines[i].startsWith('|')) {
      rows.push(splitRow(lines[i]));
      i++;
    }
    out.push(renderTable(rows));
    continue;
  }

  if (line.startsWith('- ')) {
    const items = [];
    while (i < lines.length && lines[i].startsWith('- ')) {
      items.push(lines[i].slice(2));
      i++;
    }
    out.push('<ul>' + items.map((t) => `<li>${inline(t)}</li>`).join('') + '</ul>');
    continue;
  }

  if (/^\d+\.\s/.test(line)) {
    const items = [];
    while (i < lines.length && /^\d+\.\s/.test(lines[i])) {
      let item = inline(lines[i].replace(/^\d+\.\s+/, ''));
      i++;
      const sub = [];
      while (i < lines.length && /^\s+- /.test(lines[i])) {
        sub.push(lines[i].replace(/^\s+- /, ''));
        i++;
      }
      if (sub.length) item += '<ul>' + sub.map((t) => `<li>${inline(t)}</li>`).join('') + '</ul>';
      items.push(`<li>${item}</li>`);
    }
    out.push('<ol>' + items.join('\n') + '</ol>');
    continue;
  }

  const para = [];
  while (i < lines.length && lines[i].trim() !== '' && !/^(#{1,6}\s|\||- |```|\d+\.\s)/.test(lines[i])) {
    para.push(lines[i].trim());
    i++;
  }
  out.push(`<p>${inline(para.join(' '))}</p>`);
}

const CSS = `
html,body{margin:0;background:#120a1f;color:#f3eefc;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;line-height:1.5}
main{max-width:1400px;margin:0 auto;padding:16px}
h1,h2,h3{color:#fff}h2{margin-top:2.2em;border-top:1px solid #3a2a5a;padding-top:.8em}
code{background:#2a1a45;padding:1px 5px;border-radius:4px;font-size:.9em}
.dia{overflow-x:auto;background:#1a1030;border:1px solid #3a2a5a;border-radius:8px;padding:12px;margin:12px 0}
.tw{overflow-x:auto;margin:12px 0}
table{border-collapse:collapse;width:100%;font-size:.9em}
th,td{border:1px solid #3a2a5a;padding:6px 8px;text-align:left;vertical-align:top}
th{background:#2a1a45}tr.n td{background:#3a1030}
li{margin:.25em 0}a{color:#3fd1ff}
`;

function page(svgs) {
  const body = out.join('\n').replace(/<!--DIA (\d+)-->/g, (m, n) => svgs[Number(n)]);
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>PUMPLEX flowchart</title>
<style>${CSS}</style></head><body><main>
${body}
</main></body></html>
`;
}

// The page that draws the diagrams in the browser and sends the SVG back.
const drawPage = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>PUMPLEX flowchart build</title></head>
<body style="background:#120a1f;color:#f3eefc;font-family:system-ui,sans-serif">
<p id="msg">Drawing ${diagrams.length} diagrams...</p>
<div id="work"></div>
<script src="${MERMAID}"></script>
<script>
(async function () {
  var msg = document.getElementById('msg');
  var sources = ${JSON.stringify(diagrams).replace(/</g, '\\u003c')};
  var svgs = [];
  var errors = [];
  try {
    mermaid.initialize({ startOnLoad: false, theme: 'dark', flowchart: { useMaxWidth: false } });
    for (var n = 0; n < sources.length; n++) {
      try {
        var res = await mermaid.render('dia' + n, sources[n], document.getElementById('work'));
        svgs.push(res.svg);
      } catch (e) {
        svgs.push('');
        errors.push('Diagram ' + n + ': ' + (e && e.message ? e.message : e));
      }
    }
  } catch (e) {
    errors.push('Mermaid did not load: ' + (e && e.message ? e.message : e));
  }
  var r = await fetch('/save', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ svgs: svgs, errors: errors })
  });
  msg.textContent = await r.text();
})();
</script>
</body></html>
`;

const server = createServer((req, res) => {
  if (req.method === 'GET' && req.url === '/') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(drawPage);
    return;
  }
  if (req.method === 'POST' && req.url === '/save') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      let text;
      let code = 0;
      try {
        const data = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        if (data.errors.length || data.svgs.length !== diagrams.length) {
          text = 'NOT written. ' + data.errors.join(' | ');
          code = 1;
        } else {
          writeFileSync(join(dir, 'flowchart.html'), page(data.svgs), 'utf8');
          text = `Wrote flowchart.html with ${diagrams.length} diagrams.`;
        }
      } catch (e) {
        text = 'NOT written. ' + e.message;
        code = 1;
      }
      console.log(text);
      res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end(text, () => {
        server.close();
        process.exit(code);
      });
    });
    return;
  }
  res.writeHead(404);
  res.end();
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`Open http://localhost:${PORT}/ in a browser. Waiting for the diagrams...`);
});

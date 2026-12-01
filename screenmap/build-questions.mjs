// Build open-questions.html from open-questions.md (same folder).
// Usage: node screenmap/build-questions.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = import.meta.dirname;
const src = readFileSync(join(dir, 'open-questions.md'), 'utf8');
const lines = src.split(/\r?\n/);
let openRows = 0;

function esc(s) {
  return s
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function inline(text) {
  return esc(text)
    .replace(/`([^`]+)`/g, '<code>$1</code>')
    .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>')
    .replace(/&lt;br&gt;/g, '<br>');
}

function splitRow(line) {
  return line
    .trim()
    .replace(/^\|/, '')
    .replace(/\|$/, '')
    .split('|')
    .map((c) => c.trim());
}

function isSeparator(cells) {
  return cells.every((c) => /^:?-{3,}:?$/.test(c));
}

function renderTable(rows) {
  const header = rows[0];
  const body = rows.slice(1).filter((r) => !isSeparator(r));
  const numCol = header.indexOf('#');
  const statusCol = header.indexOf('Status');

  const head =
    '<tr>' + header.map((h) => `<th>${inline(h)}</th>`).join('') + '<th>Your answer</th></tr>';
  const trs = body.map((cells) => {
    const id = numCol >= 0 ? cells[numCol] : '';
    const m = id.match(/^Q(\d+)$/);
    const isOpen = m && statusCol >= 0 && cells[statusCol] === 'OPEN';
    const tds = cells.map((c) => `<td>${inline(c)}</td>`);
    if (isOpen) {
      openRows++;
      tds.push(
        `<td><textarea class="ans" data-q="${m[1]}" rows="3" aria-label="Your answer to ${esc(id)}"></textarea></td>`
      );
    } else {
      tds.push('<td></td>');
    }
    return '<tr>' + tds.join('') + '</tr>';
  });
  return `<div class="twrap"><table><thead>${head}</thead><tbody>${trs.join('')}</tbody></table></div>`;
}

const out = [];
let i = 0;
while (i < lines.length) {
  const line = lines[i];
  if (line.trim() === '') {
    i++;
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
  const para = [];
  while (i < lines.length && lines[i].trim() !== '' && !/^(#{1,6}\s|\||- )/.test(lines[i])) {
    para.push(lines[i].trim());
    i++;
  }
  out.push(`<p>${inline(para.join(' '))}</p>`);
}

const CSS = `
:root {
  --bg: #120a1f;
  --text: #f3eefc;
  --panel: #1d1230;
  --line: #3a2a57;
  --lime: #c6ff3d;
  --pink: #ff4fa3;
  --grey: #6e6480;
}
:root { color-scheme: dark; }
html, body { background: var(--bg); color: var(--text); margin: 0; }
body {
  font-family: system-ui, -apple-system, "Segoe UI", Roboto, Arial, sans-serif;
  font-size: 16px;
  line-height: 1.45;
}
.wrap { max-width: 1100px; margin: 0 auto; padding: 0 16px 40px; box-sizing: border-box; }
h1 { color: var(--lime); font-size: 28px; margin: 24px 0 8px; }
h2 { color: var(--lime); font-size: 22px; margin: 28px 0 8px; }
p { margin: 8px 0; overflow-wrap: anywhere; }
ul { padding-left: 22px; margin: 8px 0; }
li { margin: 4px 0; overflow-wrap: anywhere; }
code {
  background: var(--panel);
  border: 1px solid var(--line);
  border-radius: 4px;
  padding: 0 4px;
  font-family: ui-monospace, Consolas, monospace;
  font-size: 14px;
}
.bar {
  position: sticky;
  top: 0;
  z-index: 5;
  background: var(--bg);
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 12px;
  padding: 10px 0;
  border-bottom: 1px solid var(--line);
}
#counts { font-weight: 700; letter-spacing: 0.03em; }
button {
  min-height: 44px;
  padding: 0 16px;
  border-radius: 8px;
  border: 1px solid var(--lime);
  background: transparent;
  color: var(--lime);
  font: inherit;
  font-weight: 600;
  cursor: pointer;
}
.twrap {
  max-width: 100%;
  overflow-x: auto;
  -webkit-overflow-scrolling: touch;
  border: 1px solid var(--line);
  border-radius: 10px;
  background: var(--panel);
  margin: 12px 0 20px;
}
table { border-collapse: separate; border-spacing: 0; width: 100%; min-width: 900px; }
th, td {
  padding: 10px 12px;
  border-bottom: 1px solid var(--line);
  text-align: left;
  vertical-align: top;
  overflow-wrap: anywhere;
}
th { color: var(--lime); font-size: 14px; font-weight: 600; }
tr:last-child td { border-bottom: none; }
tr.done td:first-child { box-shadow: inset 4px 0 0 var(--lime); }
td:first-child { font-weight: 700; white-space: nowrap; }
textarea.ans {
  display: block;
  box-sizing: border-box;
  width: 100%;
  min-width: 220px;
  margin: 0;
  padding: 8px;
  background: var(--bg);
  color: var(--text);
  border: 1px solid var(--line);
  border-radius: 6px;
  font-family: inherit;
  font-size: 16px;
  line-height: 1.4;
  resize: vertical;
}
textarea.ans:focus { outline: 2px solid var(--lime); outline-offset: 1px; }
`;

const JS = `
(function () {
  var PREFIX = 'pumplex-question-';
  var areas = Array.prototype.slice.call(document.querySelectorAll('textarea.ans'));
  var counts = document.getElementById('counts');
  var copyBtn = document.getElementById('copy');

  function keyOf(area) {
    return PREFIX + area.getAttribute('data-q');
  }
  function answered(area) {
    return area.value.trim() !== '';
  }
  function refresh() {
    var n = areas.filter(answered).length;
    counts.textContent = 'ANSWERED ' + n + ' \\u00B7 LEFT ' + (areas.length - n);
    areas.forEach(function (a) {
      var row = a.closest('tr');
      if (row) row.classList.toggle('done', answered(a));
    });
  }

  areas.forEach(function (area) {
    try {
      var saved = localStorage.getItem(keyOf(area));
      if (saved !== null) area.value = saved;
    } catch (e) {}
    area.addEventListener('input', function () {
      try {
        localStorage.setItem(keyOf(area), area.value);
      } catch (e) {}
      refresh();
    });
  });
  refresh();

  function answerLines() {
    var lines = [];
    areas.forEach(function (area) {
      if (!answered(area)) return;
      var text = area.value.replace(/\\r?\\n|\\r/g, ' ').trim();
      lines.push('Q' + area.getAttribute('data-q') + ' - ' + text);
    });
    if (lines.length === 0) lines.push('No answers yet.');
    return lines.join('\\n');
  }
  function fallbackCopy(text) {
    var ta = document.createElement('textarea');
    ta.value = text;
    ta.setAttribute('readonly', '');
    ta.style.position = 'fixed';
    ta.style.top = '0';
    ta.style.left = '0';
    ta.style.opacity = '0';
    document.body.appendChild(ta);
    ta.select();
    try { document.execCommand('copy'); } catch (e) {}
    document.body.removeChild(ta);
  }
  function showCopied() {
    if (!copyBtn) return;
    copyBtn.textContent = 'COPIED';
    setTimeout(function () { copyBtn.textContent = 'COPY ANSWERS'; }, 2000);
  }
  if (copyBtn) {
    copyBtn.addEventListener('click', function () {
      var text = answerLines();
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(showCopied, function () {
          fallbackCopy(text);
          showCopied();
        });
      } else {
        fallbackCopy(text);
        showCopied();
      }
    });
  }
})();
`;

const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PUMPLEX open questions</title>
<style>${CSS}</style>
</head>
<body>
<div class="wrap">
<div class="bar">
<span id="counts">ANSWERED 0 &middot; LEFT ${openRows}</span>
<div class="btns">
<button type="button" id="copy">COPY ANSWERS</button>
</div>
</div>
${out.join('\n')}
</div>
<script>${JS}</script>
</body>
</html>
`;

writeFileSync(join(dir, 'open-questions.html'), html, 'utf8');
console.log(`Wrote open-questions.html with ${openRows} open questions.`);

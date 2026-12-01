// Build flow-check-plan.html from flow-check-plan.md (same folder).
// Usage: node screenmap/build-check-plan.mjs
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = import.meta.dirname;
const src = readFileSync(join(dir, 'flow-check-plan.md'), 'utf8');
const lines = src.split(/\r?\n/);
let stepRows = 0;
const planSteps = new Set();

// Seed: the owner's recorded results, from the fenced blocks of check-results.md.
// Lines are "STEP PASS", "STEP FAIL - note" or "STEP NOTE - note". No file or block: no seed.
const seed = new Map();
const resultsPath = join(dir, 'check-results.md');
if (existsSync(resultsPath)) {
  // Every fenced block is read. A later block wins (round 2 over round 1).
  const blocks = readFileSync(resultsPath, 'utf8').matchAll(/```[^\n]*\r?\n([\s\S]*?)\r?\n\s*```/g);
  for (const m of blocks) {
    for (const ln of m[1].split(/\r?\n/)) {
      const r = ln.match(/^(\S+)\s+(PASS|FAIL|NOTE)(?:\s+-\s+(.*))?\s*$/);
      if (r) seed.set(r[1], { mark: r[2], note: (r[3] || '').trim() });
    }
  }
}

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
    .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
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

function ctl(step) {
  const s = esc(step);
  const mark = seed.has(step) ? seed.get(step).mark : '';
  return (
    '<span class="ctl">' +
    `<label><input type="checkbox" class="pass" data-step="${s}"${mark === 'PASS' ? ' checked' : ''}> pass</label>` +
    `<label><input type="checkbox" class="fail" data-step="${s}"${mark === 'FAIL' ? ' checked' : ''}> fail</label>` +
    '</span>'
  );
}

function renderTable(rows) {
  const header = rows[0];
  const body = rows.slice(1).filter((r) => !isSeparator(r));
  const passCol = header.indexOf('Pass?');
  const tagCol = header.indexOf('Tag');
  const numCol = header.indexOf('#');
  const hasPass = passCol >= 0;

  const head =
    '<tr>' +
    header.map((h) => `<th>${inline(h)}</th>`).join('') +
    (hasPass ? '<th>Notes</th>' : '') +
    '</tr>';
  const trs = body.map((cells) => {
    const step = numCol >= 0 ? cells[numCol] : '';
    // '[ ] again': the step text changed after the recorded check. Drop its recorded mark and note.
    const again = hasPass && cells[passCol] === '[ ] again';
    if (again) seed.delete(step);
    const tds = cells.map((c, idx) => {
      if (hasPass && idx === passCol) {
        if (step && (c === '[ ]' || again)) {
          stepRows++;
          planSteps.add(step);
          return `<td>${ctl(step)}${again ? '<span class="tag again">CHECK AGAIN</span>' : ''}</td>`;
        }
        return `<td>${inline(c)}</td>`;
      }
      if (idx === tagCol && c === 'NEW') {
        return '<td><span class="tag new">NEW</span></td>';
      }
      if (idx === tagCol && c === 'EXISTS') {
        return '<td><span class="tag old">EXISTS</span></td>';
      }
      return `<td>${inline(c)}</td>`;
    });
    if (hasPass) {
      tds.push(
        step
          ? `<td><textarea class="note" data-step="${esc(step)}" rows="2" aria-label="Notes for step ${esc(step)}">${seed.has(step) ? esc(seed.get(step).note) : ''}</textarea></td>`
          : '<td></td>'
      );
    }
    const mark = step && seed.has(step) ? seed.get(step).mark : '';
    const cls = mark === 'PASS' ? ' class="row-pass"' : mark === 'FAIL' ? ' class="row-fail"' : '';
    return `<tr${cls}>` + tds.join('') + '</tr>';
  });

  return (
    `<div class="twrap${hasPass ? ' tpass' : ''}"><table>` +
    `<thead>${head}</thead><tbody>${trs.join('')}</tbody></table></div>`
  );
}

// Build the body from the markdown.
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
  while (
    i < lines.length &&
    lines[i].trim() !== '' &&
    !/^(#{1,6}\s|\||- )/.test(lines[i])
  ) {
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
.tpass table { min-width: 620px; }
table { border-collapse: separate; border-spacing: 0; width: 100%; }
th, td {
  padding: 10px 12px;
  border-bottom: 1px solid var(--line);
  text-align: left;
  vertical-align: top;
  overflow-wrap: anywhere;
}
th { color: var(--lime); font-size: 14px; font-weight: 600; }
tr:last-child td { border-bottom: none; }
td:first-child, th:first-child { border-left: 4px solid transparent; }
tr.row-pass td:first-child { border-left-color: var(--lime); }
tr.row-fail td:first-child { border-left-color: var(--pink); }
.tag {
  display: inline-block;
  font-size: 12px;
  font-weight: 700;
  letter-spacing: 0.04em;
  padding: 2px 8px;
  border-radius: 999px;
  white-space: nowrap;
}
.tag.new { background: var(--pink); color: var(--bg); }
.tag.old { background: var(--grey); color: var(--text); }
.tag.again { border: 1px solid var(--lime); color: var(--lime); }
.ctl { display: flex; flex-wrap: wrap; gap: 4px 16px; }
label {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  min-height: 44px;
  min-width: 44px;
  padding: 0 6px;
  cursor: pointer;
  white-space: nowrap;
}
input[type="checkbox"] {
  width: 22px;
  height: 22px;
  margin: 0;
  flex: 0 0 22px;
  accent-color: var(--lime);
  cursor: pointer;
}
input.fail { accent-color: var(--pink); }
.btns { display: flex; flex-wrap: wrap; gap: 8px; }
textarea.note {
  display: block;
  box-sizing: border-box;
  width: 100%;
  min-width: 180px;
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
textarea.note:focus { outline: 2px solid var(--lime); outline-offset: 1px; }
`;

const seededSteps = [...seed.keys()].filter((st) => planSteps.has(st));
for (const st of seed.keys()) {
  if (!planSteps.has(st)) console.warn(`Warning: seed step ${st} is not in the plan.`);
}
let seedPass = 0;
let seedFail = 0;
for (const st of seededSteps) {
  if (seed.get(st).mark === 'PASS') seedPass++;
  if (seed.get(st).mark === 'FAIL') seedFail++;
}

const JS = `
(function () {
  var PREFIX = 'pumplex-check-';
  var passes = Array.prototype.slice.call(document.querySelectorAll('input.pass'));
  var fails = Array.prototype.slice.call(document.querySelectorAll('input.fail'));
  var counts = document.getElementById('counts');
  var resetBtn = document.getElementById('reset');
  var total = passes.length;
  var SEEDED = ${JSON.stringify(seededSteps).replace(/</g, '\\u003c')};

  function keyOf(box) {
    return PREFIX + box.getAttribute('data-step') + (box.classList.contains('pass') ? '-pass' : '-fail');
  }
  function save(box) {
    try {
      localStorage.setItem(keyOf(box), box.checked ? '1' : '0');
    } catch (e) {}
  }
  function paintRow(row) {
    if (!row) return;
    var p = row.querySelector('input.pass');
    var f = row.querySelector('input.fail');
    row.classList.toggle('row-pass', !!(p && p.checked));
    row.classList.toggle('row-fail', !!(f && f.checked));
  }
  function refresh() {
    var p = passes.filter(function (b) { return b.checked; }).length;
    var f = fails.filter(function (b) { return b.checked; }).length;
    counts.textContent = 'PASS ' + p + ' \\u00B7 FAIL ' + f + ' \\u00B7 LEFT ' + (total - p - f);
  }

  // Restore saved boxes: '1' on, '0' off, no key keeps the baked state. Pass and fail of one step never both stay on.
  passes.concat(fails).forEach(function (box) {
    try {
      var v = localStorage.getItem(keyOf(box));
      if (v === '1') box.checked = true;
      else if (v === '0') box.checked = false;
    } catch (e) {}
  });
  passes.forEach(function (p) {
    var row = p.closest('tr');
    var f = row ? row.querySelector('input.fail') : null;
    if (p.checked && f && f.checked) { f.checked = false; save(f); }
  });
  document.querySelectorAll('tr').forEach(paintRow);
  refresh();

  document.addEventListener('change', function (ev) {
    var box = ev.target;
    if (!box || !box.classList) return;
    if (!box.classList.contains('pass') && !box.classList.contains('fail')) return;
    var row = box.closest('tr');
    if (box.checked && row) {
      var twin = row.querySelector(box.classList.contains('pass') ? 'input.fail' : 'input.pass');
      if (twin && twin.checked) { twin.checked = false; save(twin); }
    }
    save(box);
    paintRow(row);
    refresh();
  });

  var notes = Array.prototype.slice.call(document.querySelectorAll('textarea.note'));
  var copyBtn = document.getElementById('copy');

  function noteKey(area) {
    return PREFIX + area.getAttribute('data-step') + '-note';
  }
  notes.forEach(function (area) {
    try {
      var saved = localStorage.getItem(noteKey(area));
      if (saved !== null) area.value = saved;
    } catch (e) {}
    area.addEventListener('input', function () {
      try {
        localStorage.setItem(noteKey(area), area.value);
      } catch (e) {}
    });
  });

  function resultLines() {
    var lines = ['PUMPLEX check results'];
    notes.forEach(function (area) {
      var row = area.closest('tr');
      var p = row ? row.querySelector('input.pass') : null;
      var f = row ? row.querySelector('input.fail') : null;
      var note = area.value.replace(/\\r?\\n|\\r/g, ' ').trim();
      var mark = f && f.checked ? 'FAIL' : (p && p.checked ? 'PASS' : '');
      if (!mark && !note) return;
      lines.push(area.getAttribute('data-step') + ' ' + (mark || 'NOTE') + (note ? ' - ' + note : ''));
    });
    if (lines.length === 1) lines.push('No marks yet.');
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
    setTimeout(function () { copyBtn.textContent = 'COPY RESULTS'; }, 2000);
  }
  if (copyBtn) {
    copyBtn.addEventListener('click', function () {
      var text = resultLines();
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

  if (resetBtn) {
    resetBtn.addEventListener('click', function () {
      if (!window.confirm('Clear all pass and fail marks and all notes?')) return;
      passes.concat(fails).forEach(function (b) { b.checked = false; });
      notes.forEach(function (area) { area.value = ''; });
      try {
        var keys = [];
        for (var i = 0; i < localStorage.length; i++) {
          var k = localStorage.key(i);
          if (k && k.indexOf(PREFIX) === 0) keys.push(k);
        }
        keys.forEach(function (k) { localStorage.removeItem(k); });
        // Baked seed would come back after a reload: pin it to cleared.
        SEEDED.forEach(function (st) {
          localStorage.setItem(PREFIX + st + '-pass', '0');
          localStorage.setItem(PREFIX + st + '-fail', '0');
          localStorage.setItem(PREFIX + st + '-note', '');
        });
      } catch (e) {}
      document.querySelectorAll('tr').forEach(paintRow);
      refresh();
    });
  }
})();
`;

const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PUMPLEX check plan</title>
<style>${CSS}</style>
</head>
<body>
<div class="wrap">
<div class="bar">
<span id="counts">PASS ${seedPass} &middot; FAIL ${seedFail} &middot; LEFT ${stepRows - seedPass - seedFail}</span>
<div class="btns">
<button type="button" id="reset">RESET</button>
<button type="button" id="copy">COPY RESULTS</button>
</div>
</div>
${out.join('\n')}
</div>
<script>${JS}</script>
</body>
</html>
`;

writeFileSync(join(dir, 'flow-check-plan.html'), html, 'utf8');
console.log(`Wrote flow-check-plan.html with ${stepRows} steps, seed PASS ${seedPass} FAIL ${seedFail}.`);

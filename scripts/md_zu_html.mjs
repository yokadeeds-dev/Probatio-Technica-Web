// Converts a simple Markdown report (headings, paragraphs, tables, numbered lists, links, rules) into ONE self-contained HTML file with real tables.
// Built for readability: large type, high contrast, wide spacing, light and dark mode, print friendly. No external files, no scripts.
// Usage: node scripts/md_zu_html.mjs --in report.md --out report.html [--drop "line prefix to leave out"]
import fs from 'node:fs';

const args = process.argv.slice(2);
const arg = (n, d) => { const i = args.indexOf('--' + n); return i >= 0 ? args[i + 1] : d; };
const inFile = arg('in');
const outFile = arg('out');
const drop = arg('drop', null);
if (!inFile || !outFile) { console.error('usage: --in <md> --out <html> [--drop <prefix>]'); process.exit(2); }

const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const inline = s => esc(s).replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2">$1</a>');
const slug = s => s.toLowerCase().replace(/[^\p{L}\p{N} -]/gu, '').trim().replace(/ /g, '-');
const cells = line => line.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map(c => c.trim());
const isSep = l => /^\|[\s:|-]+\|\s*$/.test(l) && l.includes('-');
const badge = t => {
  const m = { 'hart': 'hart', 'Abweichung': 'abw', 'Lücke': 'luecke', 'Qualität': 'qual', 'Notiz': 'notiz', 'verletzt': 'hart', 'verletzt, mit Vorbehalt': 'hart', 'erfüllt': 'ok', 'nicht beurteilt': 'notiz' };
  return m[t] ? ` class="b-${m[t]}"` : '';
};

const lines = fs.readFileSync(inFile, 'utf8').replace(/\r/g, '').split('\n');
let title = 'Bericht';
const out = [];
let i = 0;
while (i < lines.length) {
  const l = lines[i];
  if (!l.trim()) { i++; continue; }
  if (drop && l.startsWith(drop)) { i++; continue; }
  let m;
  if ((m = l.match(/^(#{1,3}) (.*)$/))) {
    const lvl = m[1].length;
    if (lvl === 1) title = m[2];
    out.push(`<h${lvl} id="${slug(m[2])}">${inline(m[2])}</h${lvl}>`);
    i++; continue;
  }
  if (/^---+\s*$/.test(l)) { out.push('<hr>'); i++; continue; }
  if (l.startsWith('|') && i + 1 < lines.length && isSep(lines[i + 1])) {
    const head = cells(l);
    i += 2;
    const rows = [];
    while (i < lines.length && lines[i].startsWith('|')) { rows.push(cells(lines[i])); i++; }
    const emptyHead = head.every(c => c === '');
    let h = '<div class="tw"><table>';
    if (!emptyHead) h += '<thead><tr>' + head.map(c => `<th>${inline(c)}</th>`).join('') + '</tr></thead>';
    h += '<tbody>';
    for (const r of rows) {
      h += '<tr>' + r.map((c, k) => (emptyHead && k === 0) ? `<th scope="row">${inline(c)}</th>` : `<td${badge(c)}>${inline(c)}</td>`).join('') + '</tr>';
    }
    h += '</tbody></table></div>';
    out.push(h);
    continue;
  }
  if (/^\d+\. /.test(l)) {
    const items = [];
    while (i < lines.length && /^\d+\. /.test(lines[i])) { items.push(lines[i].replace(/^\d+\. /, '')); i++; }
    out.push('<ol>' + items.map(t => `<li>${inline(t)}</li>`).join('') + '</ol>');
    continue;
  }
  const para = [];
  while (i < lines.length && lines[i].trim() && !/^(#{1,3} |---|\|)/.test(lines[i]) && !/^\d+\. /.test(lines[i])) {
    if (drop && lines[i].startsWith(drop)) { i++; continue; }
    para.push(lines[i].trim()); i++;
  }
  if (para.length) out.push(`<p>${inline(para.join(' '))}</p>`);
}

const css = `
:root{--bg:#ffffff;--fg:#111111;--muted:#444444;--line:#8a96a3;--head:#dfe8f2;--zebra:#f3f6f9;--link:#0b4aa8;--accent:#0b3d7a;
--hart:#f6c9c9;--abw:#f9dfb8;--luecke:#fbeeb0;--qual:#d6e4f7;--notiz:#e6e6e6;--ok:#cfe9d0}
@media (prefers-color-scheme:dark){:root{--bg:#14181d;--fg:#f2f2f2;--muted:#c4c9cf;--line:#5b6671;--head:#26303b;--zebra:#1b2128;--link:#8ec1ff;--accent:#9cc7ff;
--hart:#6a2a2a;--abw:#6a4a1f;--luecke:#5f5618;--qual:#25446b;--notiz:#3a3f45;--ok:#24502a}}
html{font-size:18px}
body{margin:0;background:var(--bg);color:var(--fg);font-family:"Segoe UI",system-ui,-apple-system,Arial,sans-serif;line-height:1.65}
main{max-width:1000px;margin:0 auto;padding:32px 24px 80px}
h1{font-size:2rem;line-height:1.25;margin:0 0 24px;color:var(--accent)}
h2{font-size:1.5rem;margin:48px 0 16px;padding-top:12px;border-top:3px solid var(--accent);color:var(--accent)}
h3{font-size:1.2rem;margin:36px 0 12px}
p{margin:0 0 16px;max-width:75ch}
a{color:var(--link);text-underline-offset:3px}
hr{border:0;border-top:1px solid var(--line);margin:32px 0}
ol{margin:0 0 20px;padding-left:1.6em;max-width:80ch}
li{margin:0 0 8px}
.tw{overflow-x:auto;margin:8px 0 24px}
table{border-collapse:collapse;width:100%;font-size:.95rem}
th,td{border:1px solid var(--line);padding:10px 12px;text-align:left;vertical-align:top}
thead th{background:var(--head);position:sticky;top:0}
tbody th{background:var(--head);width:11em}
tbody tr:nth-child(even) td{background:var(--zebra)}
td.b-hart{background:var(--hart)!important;font-weight:600}
td.b-abw{background:var(--abw)!important;font-weight:600}
td.b-luecke{background:var(--luecke)!important;font-weight:600}
td.b-qual{background:var(--qual)!important;font-weight:600}
td.b-notiz{background:var(--notiz)!important;font-weight:600}
td.b-ok{background:var(--ok)!important;font-weight:600}
@media print{html{font-size:12pt}main{max-width:none;padding:0}thead th{position:static}h2{break-after:avoid}table{break-inside:auto}tr{break-inside:avoid}}
`;
const html = `<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(title)}</title>
<style>${css}</style>
</head>
<body>
<main>
${out.join('\n')}
</main>
</body>
</html>
`;
fs.writeFileSync(outFile, html, 'utf8');
console.log(`wrote ${outFile}: ${out.filter(x => x.startsWith('<div class="tw">')).length} tables, ${out.filter(x => /^<h[123]/.test(x)).length} headings, ${html.length} chars`);

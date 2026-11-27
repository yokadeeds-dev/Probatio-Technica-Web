// Fetches page text from an ALREADY LOGGED-IN Chrome (remote debugging port) and writes it to local files.
// Nothing is printed except counts, so the content never reaches a cloud model by accident.
// Usage: node scripts/holen_text.mjs --urls urls.txt --out <roh-folder> [--port 9222] [--selector .ld-tabs-content] [--de yes|no]
// With --de yes the page language toggle (EN/DE) is used: EN is read first, then DE (machine translation), then EN is restored.
import fs from 'node:fs';
import path from 'node:path';

const args = process.argv.slice(2);
const arg = (n, d) => { const i = args.indexOf('--' + n); return i >= 0 ? args[i + 1] : d; };
const urlsFile = arg('urls');
const outDir = arg('out');
const port = arg('port', '9222');
const selector = arg('selector', '.ld-tabs-content');
const withDe = arg('de', 'yes') === 'yes';
if (!urlsFile || !outDir) { console.error('usage: --urls <file> --out <folder>'); process.exit(2); }

const urls = fs.readFileSync(urlsFile, 'utf8').split(/\r?\n/).map(s => s.trim()).filter(s => s && !s.startsWith('#'));
fs.mkdirSync(outDir, { recursive: true });
const sleep = ms => new Promise(r => setTimeout(r, ms));

const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = pages.find(p => p.type === 'page');
if (!page) { console.error('no page in debug chrome'); process.exit(3); }

// A hidden or minimized window blocks the page translation: restore the window and bring it to the front first.
try {
  const ver = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json();
  const bws = new WebSocket(ver.webSocketDebuggerUrl);
  await new Promise((res, rej) => { bws.onopen = res; bws.onerror = () => rej(new Error('browser ws failed')); });
  let bid = 0; const bpend = new Map();
  bws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && bpend.has(d.id)) { bpend.get(d.id)(d); bpend.delete(d.id); } };
  const bsend = (method, params = {}) => new Promise(res => { const i = ++bid; bpend.set(i, res); bws.send(JSON.stringify({ id: i, method, params })); });
  const w = await bsend('Browser.getWindowForTarget', { targetId: page.id });
  if (w.result) await bsend('Browser.setWindowBounds', { windowId: w.result.windowId, bounds: { windowState: 'normal' } });
  bws.close();
} catch { console.log('note: could not restore the window state'); }
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((res, rej) => { ws.onopen = res; ws.onerror = () => rej(new Error('ws failed')); });

let nextId = 0;
const pending = new Map();
const listeners = [];
ws.onmessage = m => {
  const d = JSON.parse(m.data);
  if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); }
  else listeners.forEach(f => f(d));
};
const send = (method, params = {}) => new Promise(res => { const i = ++nextId; pending.set(i, res); ws.send(JSON.stringify({ id: i, method, params })); });
const evalJs = async expr => {
  const r = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true });
  if (r.result && r.result.exceptionDetails) throw new Error('evaluate failed');
  return r.result && r.result.result ? r.result.result.value : undefined;
};
await send('Page.enable');
await send('Page.bringToFront');
await send('Emulation.setFocusEmulationEnabled', { enabled: true });
const navigate = async url => {
  await send('Page.bringToFront');
  let done;
  const loaded = new Promise(res => { done = res; });
  const f = d => { if (d.method === 'Page.loadEventFired') done(); };
  listeners.push(f);
  await send('Page.navigate', { url });
  await Promise.race([loaded, sleep(60000)]);
  listeners.splice(listeners.indexOf(f), 1);
  await sleep(1500);
};
const isDe = () => evalJs(`document.body.innerText.includes('Maschinelle Übersetzung')`);
const findToggle = which => `[...document.querySelectorAll('.mfgh-translate button, .mfgh-translate [role=button], button')].find(b => { const t=(b.textContent||'').trim(); const a=(b.getAttribute('aria-label')||''); return t==='${which === 'de' ? 'DE' : 'EN'}' || a.includes('${which === 'de' ? 'Deutsch' : 'English'}'); })`;
const clickLang = which => evalJs(`(() => { const b=${findToggle(which)}; if(b){b.click();return true;} return false; })()`);
// Real mouse click through the debug protocol (some toggles ignore script clicks).
const realClick = async which => {
  const rect = await evalJs(`(() => { const b=${findToggle(which)}; if(!b) return null; b.scrollIntoView({block:'center'}); const r=b.getBoundingClientRect(); return {x:r.left+r.width/2, y:r.top+r.height/2}; })()`);
  if (!rect) return false;
  await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x: rect.x, y: rect.y });
  await send('Input.dispatchMouseEvent', { type: 'mousePressed', x: rect.x, y: rect.y, button: 'left', clickCount: 1 });
  await send('Input.dispatchMouseEvent', { type: 'mouseReleased', x: rect.x, y: rect.y, button: 'left', clickCount: 1 });
  return true;
};
// true while a translation runs or is done; the hint "click DE to translate" does NOT count
const translating = () => evalJs(`(() => { const s=(document.querySelector('.mfgh-translate-status')||{}).textContent||''; const t=document.body.innerText; return /%/.test(s) || t.includes('Maschinelle Übersetzung'); })()`);
const switchTo = async which => {
  const found = await clickLang(which);
  await sleep(3000);
  if (which === 'de' && !(await translating())) { await realClick('de'); await sleep(3000); }
  if (which === 'de' && !(await translating())) { await realClick('de'); await sleep(3000); }
  if (which === 'en' && (await isDe())) { await realClick('en'); await sleep(2000); }
  return found;
};
const waitDe = async () => {
  for (let i = 0; i < 120; i++) {
    const ok = await evalJs(`(() => { const t=document.body.innerText; const s=(document.querySelector('.mfgh-translate-status')||{}).textContent||''; return t.includes('Maschinelle Übersetzung') && !/%/.test(s); })()`);
    if (ok) { await sleep(1500); return true; }
    await sleep(1000);
  }
  return false;
};
const waitEn = async () => {
  for (let i = 0; i < 30; i++) { if (!(await isDe())) { await sleep(800); return true; } await sleep(500); }
  return false;
};
const readText = () => evalJs(`((document.querySelector(${JSON.stringify(selector)})||{}).innerText||'')`);

const slugOf = (u, i) => {
  let last = u.replace(/\/+$/, '').split('/').pop();
  try { last = decodeURIComponent(last); } catch { /* keep */ }
  return String(i + 1).padStart(2, '0') + '_' + last.replace(/[^A-Za-z0-9-]+/g, '_').replace(/^_+|_+$/g, '');
};

let failed = 0;
for (let i = 0; i < urls.length; i++) {
  const slug = slugOf(urls[i], i);
  await navigate(urls[i]);
  if (await isDe()) { await switchTo('en'); await waitEn(); }
  const en = await readText();
  fs.writeFileSync(path.join(outDir, slug + '.en.txt'), en, 'utf8');
  let deLen = -1;
  if (withDe) {
    const found = await switchTo('de');
    if (await waitDe()) {
      const de = await readText();
      fs.writeFileSync(path.join(outDir, slug + '.de.txt'), de, 'utf8');
      deLen = de.length;
    } else { failed++; console.log(`  DE not reached (toggle found: ${found}, translation note visible: ${await translating()})`); }
    await switchTo('en');
    await waitEn();
  }
  console.log(`${slug}: EN ${en.length} chars, DE ${deLen} chars`);
  if (en.length < 200) failed++;
}
if (await isDe()) { await switchTo('en'); await waitEn(); }
console.log(`language restored to EN: ${!(await isDe())}`);
ws.close();
process.exit(failed ? 1 : 0);

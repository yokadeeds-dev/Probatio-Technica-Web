// Reports which security headers a page document is served with (yes/no only, no header values), via a logged-in Chrome debug port.
// Usage: node scripts/header_scan.mjs --url <page url> [--port 9222]
// Output: one line per header (present yes/no), the status code and the server product name. Cookie values and other header values are never printed.
const args = process.argv.slice(2);
const arg = (n, d) => { const i = args.indexOf('--' + n); return i >= 0 ? args[i + 1] : d; };
const url = arg('url');
const port = arg('port', '9222');
if (!url) { console.error('usage: --url <page url>'); process.exit(2); }
const sleep = ms => new Promise(r => setTimeout(r, ms));
const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = pages.find(p => p.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise(r => { ws.onopen = r; });
let id = 0; const pending = new Map(); const events = [];
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && pending.has(d.id)) { pending.get(d.id)(d); pending.delete(d.id); } else events.push(d); };
const send = (method, params = {}) => new Promise(res => { const i = ++id; pending.set(i, res); ws.send(JSON.stringify({ id: i, method, params })); });
await send('Network.enable');
await send('Page.enable');
await send('Page.bringToFront');
await send('Page.navigate', { url });
await sleep(8000);
const doc = events.filter(e => e.method === 'Network.responseReceived' && e.params.type === 'Document').pop();
if (!doc) { console.log('no document response seen'); ws.close(); process.exit(1); }
const h = Object.fromEntries(Object.entries(doc.params.response.headers).map(([k, v]) => [k.toLowerCase(), v]));
const want = ['strict-transport-security', 'content-security-policy', 'x-frame-options', 'x-content-type-options', 'referrer-policy', 'permissions-policy'];
console.log(`status ${doc.params.response.status}; protocol ${doc.params.response.protocol}; same url: ${doc.params.response.url === url}`);
for (const k of want) console.log(`${k}: ${k in h ? 'yes' : 'no'}`);
console.log(`server: ${(h['server'] || 'none').split('/')[0]}`);
console.log(`cache-control present: ${'cache-control' in h ? 'yes' : 'no'}`);
ws.close();

// Real-browser smoke for a built Harbor Dispatch web bundle (order 20449).
//
// Usage:
//   node web_smoke.mjs <build/web dir> <out.png> [path-with-hash] [waitMs] [--json-out path]
//
// Serves the directory on 127.0.0.1, launches a headless Edge/Chrome with a
// throw-away profile, opens the app, waits for Flutter to paint, grabs a real
// screenshot and then enables the Flutter web semantics tree so the visible
// text can be read back as plain DOM text.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { spawn } from 'node:child_process';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const root = path.resolve(process.argv[2]);
const outPng = path.resolve(process.argv[3]);
const appPath = process.argv[4] && !process.argv[4].startsWith('--') ? process.argv[4] : '/';
const waitMs = Number(process.argv[5] && !process.argv[5].startsWith('--') ? process.argv[5] : 7000);
const jsonIdx = process.argv.indexOf('--json-out');
const jsonOut = jsonIdx > 0 ? path.resolve(process.argv[jsonIdx + 1]) : null;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.css': 'text/css',
  '.bin': 'application/octet-stream',
  '.symbols': 'text/plain',
  '.ico': 'image/x-icon',
  '.map': 'application/json',
};

const server = http.createServer((req, res) => {
  const u = new URL(req.url, 'http://localhost');
  let rel = decodeURIComponent(u.pathname);
  if (rel.endsWith('/')) rel += 'index.html';
  const file = path.join(root, rel.replace(/^\/+/, ''));
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    res.writeHead(404, { 'content-type': 'text/plain' });
    res.end('not found');
    return;
  }
  res.writeHead(200, {
    'content-type': MIME[path.extname(file)] || 'application/octet-stream',
    'cache-control': 'no-store',
  });
  fs.createReadStream(file).pipe(res);
});
await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
const serverPort = server.address().port;

const browserCandidates = [
  process.env.HARBOR_BROWSER || '',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe',
];
const browser = browserCandidates.find((p) => p && fs.existsSync(p));
if (!browser) {
  console.error('no Chromium browser found');
  process.exit(2);
}

const getFreePort = () => new Promise((resolve) => {
  const s = http.createServer();
  s.listen(0, '127.0.0.1', () => {
    const p = s.address().port;
    s.close(() => resolve(p));
  });
});
const debugPort = await getFreePort();
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'harbor-web-smoke-'));
const browserProc = spawn(
  browser,
  [
    '--headless=new',
    '--disable-gpu',
    '--no-first-run',
    '--no-default-browser-check',
    '--hide-scrollbars',
    `--remote-debugging-port=${debugPort}`,
    `--user-data-dir=${profile}`,
    '--window-size=430,900',
    'about:blank',
  ],
  { stdio: 'ignore' },
);

async function getWs() {
  for (let i = 0; i < 80; i += 1) {
    try {
      const list = await (await fetch(`http://127.0.0.1:${debugPort}/json/list`)).json();
      const page = list.find((x) => x.type === 'page');
      if (page) return page.webSocketDebuggerUrl;
    } catch (_) {}
    await sleep(250);
  }
  throw new Error('no CDP page target');
}

const summary = {
  browser: path.basename(browser),
  appPath,
  title: '',
  url: '',
  screenshot: outPng,
  screenshotBytes: 0,
  semanticsText: '',
  hadBootFailureText: false,
  hadBoardText: false,
  consoleErrors: [],
  exceptions: [],
};

try {
  const wsUrl = await getWs();
  const ws = new WebSocket(wsUrl);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
  });
  let seq = 0;
  const pending = new Map();
  const events = [];
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data);
    if (m.id && pending.has(m.id)) {
      const { resolve, reject } = pending.get(m.id);
      pending.delete(m.id);
      if (m.error) reject(new Error(JSON.stringify(m.error)));
      else resolve(m.result);
    } else if (m.method) {
      events.push(m);
    }
  };
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    const id = ++seq;
    pending.set(id, { resolve, reject });
    ws.send(JSON.stringify({ id, method, params }));
  });
  const evaluate = async (expression) => {
    const r = await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
    if (r.exceptionDetails) return null;
    return r.result.value;
  };

  await send('Page.enable');
  await send('Runtime.enable');
  await send('Network.enable');
  await send('Network.setCacheDisabled', { cacheDisabled: true });
  await send('Emulation.setDeviceMetricsOverride', {
    width: 430,
    height: 900,
    deviceScaleFactor: 2,
    mobile: true,
  });
  await send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });

  const target = `http://127.0.0.1:${serverPort}${appPath.startsWith('/') ? '' : '/'}${appPath}`;
  await send('Page.navigate', { url: target });
  await sleep(waitMs);

  const shot = await send('Page.captureScreenshot', { format: 'png' });
  fs.mkdirSync(path.dirname(outPng), { recursive: true });
  fs.writeFileSync(outPng, Buffer.from(shot.data, 'base64'));
  summary.screenshotBytes = fs.statSync(outPng).size;

  summary.title = (await evaluate('document.title')) || '';
  summary.url = (await evaluate('location.href')) || '';

  // Flutter web parks its accessibility tree behind a placeholder. Click it
  // through the DOM (the same thing a screen reader does), wait for the
  // semantics nodes, then read the aria-labels / text out of the DOM.
  await evaluate(`(() => {
    const p = document.querySelector('flt-semantics-placeholder');
    if (!p) return 'none';
    p.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
    return 'clicked';
  })()`);
  await sleep(1800);
  const text = await evaluate(`(() => {
    const host = document.querySelector('flt-semantics-host');
    if (!host) return '';
    const pieces = [];
    for (const n of host.querySelectorAll('[aria-label]')) {
      const label = n.getAttribute('aria-label');
      if (label && label.trim()) pieces.push(label.trim());
    }
    const walker = document.createTreeWalker(host, NodeFilter.SHOW_TEXT);
    while (walker.nextNode()) {
      const t = walker.currentNode.textContent.trim();
      if (t) pieces.push(t);
    }
    return [...new Set(pieces)].join(' | ').slice(0, 40000);
  })()`);
  summary.semanticsText = text || '';
  summary.hadBootFailureText = /could not start|BOOT STOPPED|boot_failure|Unable to load asset|Unsupported dispatch board schema/i.test(summary.semanticsText);
  summary.hadBoardText = /HARBOR DISPATCH/i.test(summary.semanticsText) && /Departures/i.test(summary.semanticsText);

  if (process.env.HARBOR_SMOKE_DUMP) {
    const dom = await evaluate(`(() => {
      const host = document.querySelector('flt-semantics-host');
      if (!host) return 'NO HOST; BODY=' + document.body.innerHTML.slice(0, 2000);
      return 'SEM NODES=' + document.querySelectorAll('flt-semantics').length + '\\n' + host.outerHTML.slice(0, 30000);
    })()`);
    fs.writeFileSync(process.env.HARBOR_SMOKE_DUMP, dom || '', 'utf8');
  }

  const consoleEvents = events.filter((e) => e.method === 'Runtime.consoleAPICalled');
  for (const e of consoleEvents) {
    const txt = (e.params.args || []).map((a) => a.value ?? a.description ?? '').join(' ').slice(0, 500);
    if (e.params.type === 'error' || /exception|error/i.test(txt)) summary.consoleErrors.push(txt);
  }
  const exceptionEvents = events.filter((e) => e.method === 'Runtime.exceptionThrown');
  for (const e of exceptionEvents) {
    summary.exceptions.push(
      ((e.params.exceptionDetails.exception && e.params.exceptionDetails.exception.description) ||
        e.params.exceptionDetails.text ||
        '').slice(0, 500),
    );
  }
  ws.close();
} finally {
  try { browserProc.kill(); } catch (_) {}
  await sleep(300);
  server.close();
  try { fs.rmSync(profile, { recursive: true, force: true }); } catch (_) {}
  if (jsonOut) fs.writeFileSync(jsonOut, JSON.stringify(summary, null, 2), 'utf8');
  console.log(JSON.stringify(summary, null, 2));
}

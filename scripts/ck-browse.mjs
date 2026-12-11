#!/usr/bin/env node
// ck-browse — test a running web app in a headless browser the way a person uses it, and say
// what did not work. `verify --auto` proves its screen items with it.
//
// Usage:
//   ck-browse run <test.json>… --base <url> [--out <dir>] [--size 1280x800] [--allow-host <host>]
//                 plays each test in its own clean browser (signed out, no storage), headless, so
//                 no window ever opens. One line per test: PASS, WARN (worked, but the page threw a
//                 JavaScript error or a request failed) or FAIL with the step, the reason and what
//                 was on screen. Writes <dir>/<id>.png (the last screen) and <dir>/report.json.
//   ck-browse check <test.json>…     validates test files without a browser
//   ck-browse clean                  deletes every result of this checkout
//   ck-browse doctor                 checks Node and the browser
//
// --out defaults to a folder of this checkout in the temp folder. --base must be local (localhost,
// 127.0.0.1, *.localhost, *.test); another host needs --allow-host with its exact name, and a test
// that leaves the allowed hosts fails there. Test format: skills/verify/references/browser-tests.md.
//
// Exit: 0 every test passed (or WARN), 1 a test failed, 2 wrong usage, 3 no browser or no app.
// Zero dependencies: Node >= 22 drives an installed Chrome-family browser through the DevTools
// Protocol. $CK_CHROME overrides its path. The throwaway profile is removed however the run ends.

import { spawn, execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, writeFileSync, readFileSync, existsSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, basename, dirname, resolve } from 'node:path';

const NAME = 'ck-browse';
const die = (msg, code = 2) => { process.stderr.write(`${NAME}: ${msg}\n`); process.exit(code); };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const pos = [], opt = { 'allow-host': [] };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (!a.startsWith('--')) { pos.push(a); continue; }
    const k = a.slice(2), v = argv[++i];
    if (!['base', 'out', 'size', 'allow-host'].includes(k)) die(`unknown option ${a}`);
    if (v === undefined || v.startsWith('--')) die(`${a} needs a value`);
    if (k === 'allow-host') opt[k].push(v.toLowerCase()); else opt[k] = v;
  }
  return { pos, opt };
}

// One folder per checkout, in the temp folder under a name `ck-disk` recognises (ck-*.XXXXXX), so
// the results of a run nobody cleaned up are found and removed.
function outRoot() {
  let root = process.cwd();
  try { root = execFileSync('git', ['rev-parse', '--show-toplevel'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim(); } catch {}
  return join(tmpdir(), `${NAME}.${createHash('sha256').update(root).digest('hex').slice(0, 6)}`);
}

// ---------- test files ----------
// The action key of each step, and the companion keys it may carry.
const ACTIONS = {
  goto: [], reload: [], back: [], click: [], fill: ['value', 'env'], select: ['value'], press: [], hover: [],
  scroll: [], upload: ['file'], wait: [], expect: [], expectText: [], expectNot: [], expectNotText: [],
  expectUrl: [], expectValue: ['value'], expectCount: ['value'], expectNewTab: [],
};
const NEEDS = { fill: ['value', 'env'], select: ['value'], upload: ['file'], expectValue: ['value'], expectCount: ['value'] };

function checkSteps(file, steps) {
  if (!Array.isArray(steps) || !steps.length) die(`${file}: "steps" must be a list with at least one step`);
  steps.forEach((st, i) => {
    const at = `${file}: step ${i + 1}`;
    if (!st || typeof st !== 'object' || Array.isArray(st)) die(`${at} is not an object`);
    const acts = Object.keys(st).filter((k) => k in ACTIONS);
    if (acts.length !== 1) die(`${at} needs exactly one action (${Object.keys(ACTIONS).join(', ')}), got ${JSON.stringify(st)}`);
    const extra = Object.keys(st).filter((k) => k !== acts[0] && k !== 'timeout' && !ACTIONS[acts[0]].includes(k));
    if (extra.length) die(`${at}: "${acts[0]}" takes no "${extra[0]}"`);
    if (NEEDS[acts[0]] && !NEEDS[acts[0]].some((k) => st[k] !== undefined)) die(`${at}: "${acts[0]}" needs ${NEEDS[acts[0]].map((k) => `"${k}"`).join(' or ')}`);
  });
}

function loadTest(file, seen = []) {
  const path = resolve(file);
  if (!existsSync(path)) die(`no such test file: ${file}`);
  if (seen.includes(path)) die(`${file}: "before" loops back to itself`);
  let t;
  try { t = JSON.parse(readFileSync(path, 'utf8')); } catch (e) { die(`${file} is not valid JSON — ${e.message}`); }
  checkSteps(file, t.steps);
  const before = [].concat(t.before || []).flatMap((b) => loadTest(join(dirname(path), b), [...seen, path]).steps);
  const steps = t.steps.map((s) => ({ ...s, dir: dirname(path) }));
  if (!seen.length && !steps.some((s) => Object.keys(s).some((k) => k.startsWith('expect')))) die(`${file}: no expect… step, so it would prove nothing`);
  return {
    id: (basename(path).match(/^C-\d+/) || [basename(path, '.json')])[0].replace(/[^\w.-]/g, '-'),
    name: String(t.name || basename(path, '.json')), size: t.size, dialogs: t.dialogs === 'dismiss' ? 'dismiss' : 'accept',
    setup: before.length, steps: [...before, ...steps],
  };
}

// ---------- browser ----------
function findChrome() {
  if (process.env.CK_CHROME) return existsSync(process.env.CK_CHROME) ? process.env.CK_CHROME : null;
  for (const p of [
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/Applications/Chromium.app/Contents/MacOS/Chromium',
    '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
    '/Applications/Brave Browser.app/Contents/MacOS/Brave Browser',
  ]) if (existsSync(p)) return p;
  for (const bin of ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', 'microsoft-edge', 'brave-browser']) {
    try {
      const p = execFileSync('which', [bin], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim();
      if (p) return p;
    } catch {}
  }
  return null;
}

class CDP {
  constructor(ws) {
    this.ws = ws; this.id = 0; this.pending = new Map(); this.listeners = new Set();
    ws.onmessage = (ev) => {
      const m = JSON.parse(ev.data);
      if (m.id && this.pending.has(m.id)) {
        const { res, rej, t } = this.pending.get(m.id);
        clearTimeout(t); this.pending.delete(m.id);
        m.error ? rej(new Error(m.error.message)) : res(m.result);
      } else for (const l of this.listeners) l(m);
    };
  }
  send(method, params = {}, sessionId, timeout = 30000) {
    const id = ++this.id;
    this.ws.send(JSON.stringify({ id, method, params, sessionId }));
    return new Promise((res, rej) => {
      const t = setTimeout(() => { this.pending.delete(id); rej(new Error(`${method} timed out`)); }, timeout);
      this.pending.set(id, { res, rej, t });
    });
  }
}

async function launch(size) {
  const chrome = findChrome();
  if (!chrome) die('no Chrome-family browser found — install Chrome or set CK_CHROME=/path/to/chrome', 3);
  const dir = mkdtempSync(join(tmpdir(), `${NAME}.`));
  const proc = spawn(chrome, [
    `--user-data-dir=${dir}`, '--no-first-run', '--no-default-browser-check', '--disable-extensions',
    '--disable-background-networking', '--disable-sync', '--mute-audio', '--hide-scrollbars',
    `--window-size=${size.join(',')}`, '--headless=new', '--remote-debugging-port=0',
  ], { stdio: ['ignore', 'ignore', 'pipe'] });
  const cleanup = () => {
    try { proc.kill('SIGKILL'); } catch {}
    // Chrome's helpers may still write for a moment after the kill.
    try { rmSync(dir, { recursive: true, force: true, maxRetries: 10, retryDelay: 100 }); } catch {}
  };
  for (const s of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.on(s, () => { cleanup(); process.exit(130); });
  const wsUrl = await new Promise((res, rej) => {
    let buf = '';
    const t = setTimeout(() => rej(new Error(`the browser did not start in 20s — ${buf.slice(-300)}`)), 20000);
    proc.stderr.on('data', (d) => {
      buf += d;
      const m = buf.match(/DevTools listening on (ws:\/\/\S+)/);
      if (m) clearTimeout(t), res(m[1]);
    });
    proc.on('exit', (c) => { clearTimeout(t); rej(new Error(`the browser exited (${c}) — ${buf.slice(-300)}`)); });
  }).catch((e) => { cleanup(); die(`${e.message}\nInside a sandbox, run it again outside.`, 3); });
  const ws = new WebSocket(wsUrl);
  await new Promise((res, rej) => { ws.onopen = res; ws.onerror = () => rej(new Error('cannot connect to the browser')); })
    .catch((e) => { cleanup(); die(e.message, 3); });
  return { cdp: new CDP(ws), cleanup };
}

// ---------- what runs inside the page ----------
// Every visible element a selector names, best match first.
// text=…  controls (or, failing that, any element) showing that text
// label=… fields by their <label>, placeholder, aria-label or name
// else    CSS
const FIND = `((sel) => {
  const vis = (e) => { const r = e.getBoundingClientRect(); const s = getComputedStyle(e);
    return r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none' && Number(s.opacity) !== 0; };
  const norm = (s) => String(s || '').replace(/\\s+/g, ' ').trim().toLowerCase();
  if (sel.startsWith('text=')) {
    const want = norm(sel.slice(5));
    const label = (e) => norm(e.innerText || e.value || e.getAttribute('aria-label') || e.getAttribute('title'));
    const ctl = [...document.querySelectorAll('button,a,[role=button],[role=link],[role=tab],[role=menuitem],[role=option],[role=switch],[role=checkbox],[role=radio],input[type=submit],input[type=button],summary,label,[onclick]')].filter(vis);
    const exact = ctl.filter((e) => label(e) === want);
    if (exact.length) return exact;
    const part = ctl.filter((e) => label(e).includes(want));
    if (part.length) return part;
    const all = [...document.querySelectorAll('body *')].filter((e) => vis(e) && norm(e.innerText).includes(want));
    return all.filter((e) => ![...e.children].some((c) => norm(c.innerText).includes(want)));
  }
  if (sel.startsWith('label=')) {
    const want = norm(sel.slice(6));
    const fields = [...document.querySelectorAll('input,textarea,select,[contenteditable=""],[contenteditable=true],[role=checkbox],[role=switch],[role=combobox]')].filter(vis);
    const names = (e) => [e.labels && [...e.labels].map((l) => l.innerText).join(' '), e.getAttribute('placeholder'), e.getAttribute('aria-label'), e.getAttribute('name'), e.id].map(norm);
    const exact = fields.filter((e) => names(e).includes(want));
    return exact.length ? exact : fields.filter((e) => names(e).some((n) => n && n.includes(want)));
  }
  return [...document.querySelectorAll(sel)].filter(vis);
})`;
// The first match: where a person would click it, and what would stop them.
const LOCATE = `((sel) => {
  let els;
  try { els = ${FIND}(sel); } catch (e) { return { error: 'not a valid selector: ' + sel }; }
  const el = els[0];
  if (!el) return { missing: true };
  el.scrollIntoView({ block: 'center', inline: 'center', behavior: 'instant' });
  const r = el.getBoundingClientRect();
  const x = Math.round(r.left + r.width / 2), y = Math.round(r.top + r.height / 2);
  const top = document.elementFromPoint(x, y);
  const desc = (e) => e ? e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + (typeof e.className === 'string' && e.className ? '.' + e.className.trim().split(/\\s+/).slice(0, 2).join('.') : '') : 'nothing';
  window.__ckEl = el;
  return { x, y, tag: el.tagName.toLowerCase(), type: (el.getAttribute('type') || '').toLowerCase(),
    disabled: !!(el.disabled || el.getAttribute('aria-disabled') === 'true'),
    covered: top && (top === el || el.contains(top) || top.contains(el)) ? '' : desc(top),
    editable: /^(input|textarea)$/i.test(el.tagName) || el.isContentEditable };
})`;

const KEYS = {
  Enter: { key: 'Enter', code: 'Enter', vk: 13, text: '\r' }, Tab: { key: 'Tab', code: 'Tab', vk: 9 },
  Escape: { key: 'Escape', code: 'Escape', vk: 27 }, Backspace: { key: 'Backspace', code: 'Backspace', vk: 8 },
  Delete: { key: 'Delete', code: 'Delete', vk: 46 }, Space: { key: ' ', code: 'Space', vk: 32, text: ' ' },
  ArrowUp: { key: 'ArrowUp', code: 'ArrowUp', vk: 38 }, ArrowDown: { key: 'ArrowDown', code: 'ArrowDown', vk: 40 },
  ArrowLeft: { key: 'ArrowLeft', code: 'ArrowLeft', vk: 37 }, ArrowRight: { key: 'ArrowRight', code: 'ArrowRight', vk: 39 },
};

// ---------- run ----------
const sizeOf = (v) => {
  const s = String(v).split('x').map(Number);
  if (!(s.length === 2 && s[0] > 0 && s[1] > 0)) die(`size must be WxH (got ${v})`);
  return s;
};
const isLocal = (h) => /^(localhost|127(\.\d+){3}|\[::1\]|0\.0\.0\.0)$/.test(h) || /\.(localhost|test)$/.test(h);

async function run(files, opt) {
  if (!files.length) die('run needs at least one test file');
  const tests = files.map((f) => loadTest(f));
  if (!opt.base || !/^https?:\/\//.test(opt.base)) die('no base URL — pass --base http://localhost:3000');
  const base = opt.base.replace(/\/$/, '');
  let host;
  try { host = new URL(base).hostname.toLowerCase(); } catch { die(`not a URL: ${base}`); }
  const allowed = (h) => isLocal(h) || opt['allow-host'].includes(h);
  if (!allowed(host)) die(`${host} is not a local address — pass --allow-host ${host} only for a test host the user named`);
  const defSize = sizeOf(opt.size || '1280x800');
  tests.forEach((t) => { t.px = t.size ? sizeOf(t.size) : defSize; });
  if (Number(process.versions.node.split('.')[0]) < 22) die(`needs Node >= 22 (found ${process.version})`, 3);
  const out = opt.out ? resolve(opt.out) : outRoot();
  try { await fetch(base + '/', { signal: AbortSignal.timeout(60000), redirect: 'manual' }); }
  catch { die(`the app does not answer at ${base} — start it first`, 3); }
  mkdirSync(out, { recursive: true, mode: 0o700 });

  const { cdp, cleanup } = await launch(defSize);
  const results = [];
  try {
    for (const t of tests) results.push(await play(cdp, t, { base, out, allowed }));
  } finally { cleanup(); }

  const n = (k) => results.filter((r) => r.status === k).length;
  const summary = { pass: n('pass'), warn: n('warn'), fail: n('fail') };
  writeFileSync(join(out, 'report.json'), JSON.stringify({ base, ran: new Date().toISOString(), summary, tests: results }, null, 2) + '\n');
  for (const r of results) {
    const errs = [r.jsErrors && `JavaScript error: ${r.jsErrors[0]}`, r.httpErrors && `${r.httpErrors[0].status || 'failed'} ${r.httpErrors[0].request}`].filter(Boolean).join('; ');
    if (r.status === 'fail') console.log(`FAIL  ${r.id}  ${r.name} — step ${r.failedStep}/${r.steps} ${r.action}: ${r.error}${errs ? ` | seen: ${errs}` : ''} | at ${r.url} | screen: ${r.screenshot || 'none'}`);
    else if (r.status === 'warn') console.log(`WARN  ${r.id}  ${r.name} — every step worked, but ${errs} | screen: ${r.screenshot || 'none'}`);
    else console.log(`PASS  ${r.id}  ${r.name} (${r.steps} steps; proved: ${r.proved.join(', ')})`);
  }
  console.log(`result: ${summary.pass} pass, ${summary.warn} warn, ${summary.fail} fail`);
  console.log(`report: ${join(out, 'report.json')}`);
  process.exit(summary.fail ? 1 : 0);
}

// One test, in a browser context of its own: no cookie or storage of another test reaches it.
async function play(cdp, t, { base, out, allowed }) {
  const { browserContextId } = await cdp.send('Target.createBrowserContext');
  const { targetId } = await cdp.send('Target.createTarget', { url: 'about:blank', browserContextId });
  const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
  const s = (m, p, ms) => cdp.send(m, p, sessionId, ms);
  const js = [], http = [], dialogs = [], tabs = new Map(), reqs = new Map();
  let lastNet = Date.now(), left = '';
  const inflight = new Set();
  const onEvent = (m) => {
    const p = m.params || {};
    if (m.method === 'Target.targetCreated' || m.method === 'Target.targetInfoChanged') {
      const i = p.targetInfo;
      if (i.type === 'page' && i.browserContextId === browserContextId && i.targetId !== targetId) tabs.set(i.targetId, i.url);
      return;
    }
    if (m.sessionId !== sessionId) return;
    switch (m.method) {
      case 'Runtime.exceptionThrown': js.push(String(p.exceptionDetails?.exception?.description || p.exceptionDetails?.text || 'error').split('\n')[0].slice(0, 300)); break;
      // A socket or an event stream stays open for ever: it never counts as "still loading".
      case 'Network.requestWillBeSent': if (p.type !== 'EventSource' && p.type !== 'WebSocket') inflight.add(p.requestId); lastNet = Date.now(); reqs.set(p.requestId, `${p.request.method} ${p.request.url}`); break;
      case 'Network.responseReceived': if (p.response.status >= 500) http.push({ status: p.response.status, request: (reqs.get(p.requestId) || p.response.url).slice(0, 200) }); break;
      case 'Network.loadingFailed': if (!p.canceled && p.errorText && !/ERR_ABORTED/.test(p.errorText) && !/favicon/.test(reqs.get(p.requestId) || '')) http.push({ status: 0, request: `${(reqs.get(p.requestId) || '').slice(0, 200)} — ${p.errorText}` });
      // falls through
      case 'Network.loadingFinished': inflight.delete(p.requestId); lastNet = Date.now(); break;
      case 'Page.javascriptDialogOpening': dialogs.push(`${p.type}: ${String(p.message).slice(0, 200)}`); s('Page.handleJavaScriptDialog', { accept: t.dialogs === 'accept' }).catch(() => {}); break;
      case 'Page.frameNavigated': if (!p.frame.parentId) try { const u = new URL(p.frame.url); if (/^https?:$/.test(u.protocol) && !allowed(u.hostname.toLowerCase())) left = u.hostname; } catch {} break;
    }
  };
  cdp.listeners.add(onEvent);
  await cdp.send('Target.setDiscoverTargets', { discover: true });
  await s('Page.enable'); await s('Runtime.enable'); await s('Network.enable');
  await s('Emulation.setDeviceMetricsOverride', { width: t.px[0], height: t.px[1], deviceScaleFactor: 1, mobile: t.px[0] < 600 });

  const ev = async (expr) => {
    const r = await s('Runtime.evaluate', { expression: expr, returnByValue: true, awaitPromise: true });
    if (r.exceptionDetails) throw new Error(String(r.exceptionDetails.exception?.description || r.exceptionDetails.text).split('\n')[0]);
    return r.result.value;
  };
  const q = (v) => JSON.stringify(String(v ?? ''));
  const settle = async (max = 4000) => {
    await sleep(120);
    const t0 = Date.now();
    while (Date.now() - t0 < max && (inflight.size > 0 || Date.now() - lastNet < 250)) await sleep(60);
    if (left) throw new Error(`the page left the app for ${left}, which is not a test host`);
  };
  const locate = async (sel, timeout) => {
    const t0 = Date.now();
    for (;;) {
      // A navigation in progress makes one evaluate fail; the next one sees the new page.
      const r = await ev(`${LOCATE}(${q(sel)})`).catch(() => ({ missing: true }));
      if (r && r.error) throw new Error(r.error);
      if (r && !r.missing) return r;
      if (Date.now() - t0 > timeout) throw new Error(`"${sel}" is not on screen (waited ${timeout} ms)`);
      await sleep(100);
    }
  };
  // Ready to be used: waits out a button that enables, or an overlay that fades, a moment later.
  const reach = async (sel, timeout) => {
    const t0 = Date.now();
    for (;;) {
      const r = await locate(sel, timeout);
      if (!r.disabled && !r.covered) { await s('Input.dispatchMouseEvent', { type: 'mouseMoved', x: r.x, y: r.y }); return r; }
      if (Date.now() - t0 > timeout) throw new Error(r.disabled ? `"${sel}" is disabled` : `"${sel}" is covered by ${r.covered} — a click cannot reach it`);
      await sleep(100);
    }
  };
  const clickAt = async ({ x, y }) => {
    await s('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', clickCount: 1 });
    await s('Input.dispatchMouseEvent', { type: 'mouseReleased', x, y, button: 'left', clickCount: 1 });
  };
  const press = async (name) => {
    const k = KEYS[name] || (name.length === 1 ? { key: name, code: '', vk: name.toUpperCase().charCodeAt(0), text: name } : null);
    if (!k) throw new Error(`unknown key "${name}" — one of ${Object.keys(KEYS).join(', ')} or a single character`);
    await s('Input.dispatchKeyEvent', { type: k.text ? 'keyDown' : 'rawKeyDown', key: k.key, code: k.code, windowsVirtualKeyCode: k.vk, nativeVirtualKeyCode: k.vk, text: k.text });
    await s('Input.dispatchKeyEvent', { type: 'keyUp', key: k.key, code: k.code, windowsVirtualKeyCode: k.vk, nativeVirtualKeyCode: k.vk });
  };
  const waitFor = async (what, test, timeout) => {
    const t0 = Date.now();
    for (;;) {
      if (await test().catch(() => false)) return;
      if (Date.now() - t0 > timeout) throw new Error(`${typeof what === 'function' ? await what() : what} (waited ${timeout} ms)`);
      await sleep(100);
    }
  };
  const flat = (v) => String(v ?? '').replace(/\s+/g, ' ').trim();
  const hasText = (v) => ev(`(document.body ? document.body.innerText : '').replace(/\\s+/g,' ').toLowerCase().includes(${q(flat(v).toLowerCase())})`);
  const count = (sel) => ev(`${FIND}(${q(sel)}).length`);
  const value = () => ev('(() => { const e = window.__ckEl; return !e ? null : e.isContentEditable ? e.innerText : /^(checkbox|radio)$/.test(e.type) ? String(e.checked) : e.tagName === "SELECT" ? (e.selectedOptions[0] ? e.selectedOptions[0].text : "") : e.value; })()');
  // {{run}} is new on every run, so a test that creates something never meets its own leftovers.
  const runId = Date.now().toString(36);
  const fill = (v) => String(v ?? '').replaceAll('{{run}}', runId);

  const doStep = async (st) => {
    const timeout = Number(st.timeout || 8000);
    const pageTimeout = Number(st.timeout || 45000);   // a dev server compiles a page on its first visit
    const loaded = () => waitFor('the page never finished loading', () => ev('document.readyState === "complete" || document.readyState === "interactive"'), pageTimeout);
    if (st.goto !== undefined) {
      const url = /^https?:\/\//.test(st.goto) ? st.goto : base + (String(st.goto).startsWith('/') ? '' : '/') + st.goto;
      if (!allowed(new URL(url).hostname.toLowerCase())) throw new Error(`${url} is not on a test host`);
      const r = await s('Page.navigate', { url }, pageTimeout + 5000);
      if (r.errorText) throw new Error(`${url} did not load — ${r.errorText}`);
      await loaded(); await settle();
    } else if (st.reload !== undefined) {
      await s('Page.reload'); await sleep(200); await loaded(); await settle();
    } else if (st.back !== undefined) {
      await ev('history.back()'); await sleep(200); await loaded(); await settle();
    } else if (st.click !== undefined) {
      await clickAt(await reach(st.click, timeout)); await settle();
    } else if (st.hover !== undefined) {
      await reach(st.hover, timeout); await sleep(300);
    } else if (st.fill !== undefined) {
      const secret = st.env !== undefined;
      if (secret && !process.env[st.env]) throw new Error(`the environment variable ${st.env} is not set`);
      const text = secret ? process.env[st.env] : fill(st.value);
      const r = await reach(st.fill, timeout);
      if (!r.editable) throw new Error(`"${st.fill}" is not a field that takes text (${r.tag})`);
      if (/^(date|time|datetime-local|month|week|color|range)$/.test(r.type)) {
        // A picker takes no typed text: set it as the browser does, so frameworks see the change.
        await ev(`(() => { const e = window.__ckEl; Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(e, ${q(text)}); e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true })); })()`);
      } else {
        await clickAt(r);
        await ev('(() => { const e = window.__ckEl; e.focus(); if (e.select) e.select(); else getSelection().selectAllChildren(e); })()');
        await press('Backspace');
        if (text) await s('Input.insertText', { text });
      }
      const got = await value();
      if (r.type !== 'password' && !secret && got != null && flat(got) !== flat(text)) throw new Error(`typed "${text}" into "${st.fill}" but the field shows "${String(got).slice(0, 80)}"`);
      await settle(1500);
    } else if (st.select !== undefined) {
      const r = await reach(st.select, timeout);
      if (r.tag !== 'select') throw new Error(`"${st.select}" is not a drop-down list (${r.tag})`);
      const ok = await ev(`(() => { const e = window.__ckEl, v = ${q(st.value)}.toLowerCase(); const o = [...e.options].find((o) => o.value.toLowerCase() === v || o.text.trim().toLowerCase() === v); if (!o) return false; e.value = o.value; e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true })); return true; })()`);
      if (!ok) throw new Error(`"${st.select}" has no option "${st.value}"`);
      await settle();
    } else if (st.upload !== undefined) {
      const path = resolve(st.dir, st.file);
      if (!existsSync(path)) throw new Error(`no such file to upload: ${st.file}`);
      // The real file input is usually hidden behind a styled button, so it is found by CSS alone.
      const { root } = await s('DOM.getDocument', {});
      const { nodeId } = await s('DOM.querySelector', { nodeId: root.nodeId, selector: st.upload });
      if (!nodeId) throw new Error(`no file input matches "${st.upload}"`);
      await s('DOM.setFileInputFiles', { nodeId, files: [path] }); await settle();
    } else if (st.press !== undefined) {
      await press(String(st.press)); await settle();
    } else if (st.scroll !== undefined) {
      if (typeof st.scroll === 'number') await ev(`scrollBy(0, ${st.scroll})`); else await locate(st.scroll, timeout);
      await settle(1500);
    } else if (st.wait !== undefined) {
      await sleep(Math.min(60000, Number(st.wait) || 0));
    } else if (st.expect !== undefined) {
      await waitFor(`expected "${st.expect}" on screen, it never showed`, async () => (await count(st.expect)) > 0, timeout);
    } else if (st.expectNot !== undefined) {
      await waitFor(`"${st.expectNot}" should not be there, it is still on screen`, async () => (await count(st.expectNot)) === 0, timeout);
    } else if (st.expectText !== undefined) {
      const want = fill(st.expectText);
      await waitFor(`expected the text "${want}", it never showed`, () => hasText(want), timeout);
    } else if (st.expectNotText !== undefined) {
      const bad = fill(st.expectNotText);
      await waitFor(`the text "${bad}" should not be there, it is still on screen`, async () => !(await hasText(bad)), timeout);
    } else if (st.expectUrl !== undefined) {
      await waitFor(async () => `expected the address to contain "${st.expectUrl}", it is ${await ev('location.href').catch(() => '?')}`, async () => String(await ev('location.href')).includes(st.expectUrl), timeout);
    } else if (st.expectValue !== undefined) {
      const want = fill(st.value); let got = null;
      await locate(st.expectValue, timeout);
      await waitFor(() => `expected "${st.expectValue}" to hold "${want}", it holds "${String(got).slice(0, 80)}"`, async () => { await ev(`${LOCATE}(${q(st.expectValue)})`); got = await value(); return flat(got) === flat(want); }, timeout);
    } else if (st.expectCount !== undefined) {
      let got = 0;
      await waitFor(() => `expected ${st.value} of "${st.expectCount}", found ${got}`, async () => { got = await count(st.expectCount); return got === Number(st.value); }, timeout);
    } else if (st.expectNewTab !== undefined) {
      await waitFor(() => `expected a new tab at "${st.expectNewTab}"${tabs.size ? `, got ${[...tabs.values()].join(', ')}` : ', none opened'}`, async () => [...tabs.values()].some((u) => u.includes(st.expectNewTab)), timeout);
    }
    if (left) throw new Error(`the page left the app for ${left}, which is not a test host`);
  };
  const label = (st) => { const k = Object.keys(st).find((x) => x in ACTIONS); return `${k} ${JSON.stringify(st[k])}${st.value !== undefined ? ` = ${JSON.stringify(st.value)}` : ''}`; };

  const res = { id: t.id, name: t.name, status: 'pass', steps: t.steps.length, proved: [] };
  for (let i = 0; i < t.steps.length; i++) {
    const st = t.steps[i];
    try { await doStep(st); if (i >= t.setup && Object.keys(st).some((k) => k.startsWith('expect'))) res.proved.push(label(st)); }
    catch (e) {
      res.status = 'fail'; res.failedStep = i + 1; res.action = label(st); res.error = e.message;
      if (i < t.setup) res.error += ' — in the setup ("before") steps';
      break;
    }
  }
  res.url = await ev('location.href').catch(() => '?');
  try {
    const shot = await s('Page.captureScreenshot', { format: 'png' });
    res.screenshot = join(out, `${t.id}.png`);
    writeFileSync(res.screenshot, Buffer.from(shot.data, 'base64'));
  } catch { delete res.screenshot; }
  if (js.length) res.jsErrors = [...new Set(js)].slice(0, 10);
  if (http.length) res.httpErrors = http.slice(0, 15);
  if (dialogs.length) res.dialogs = dialogs.slice(0, 10);
  if (tabs.size) res.newTabs = [...tabs.values()];
  if (res.status === 'pass' && (js.length || http.length)) res.status = 'warn';
  cdp.listeners.delete(onEvent);
  await cdp.send('Target.disposeBrowserContext', { browserContextId }).catch(() => {});
  return res;
}

// ---------- check / clean / doctor ----------
function check(files) {
  if (!files.length) die('check needs at least one test file');
  for (const f of files) { const t = loadTest(f); if (t.size) sizeOf(t.size); console.log(`OK  ${t.id}  ${t.name} (${t.steps.length} steps)`); }
}
function clean() {
  const root = outRoot();
  if (!existsSync(root)) { console.log('nothing to delete'); return; }
  rmSync(root, { recursive: true, force: true });
  console.log(`removed ${root}`);
}
function doctor() {
  const chrome = findChrome(), node = Number(process.versions.node.split('.')[0]) >= 22;
  console.log(`node ${process.version}${node ? '' : ' — needs >= 22'}`);
  console.log(`browser ${chrome || 'NOT FOUND — install Chrome or set CK_CHROME'}`);
  process.exit(chrome && node ? 0 : 3);
}

const [cmd, ...rest] = process.argv.slice(2);
const { pos, opt } = parseArgs(cmd && !cmd.startsWith('-') ? rest : []);
switch (cmd) {
  case 'run': run(pos, opt).catch((e) => die(e.message, 3)); break;
  case 'check': check(pos); break;
  case 'clean': clean(); break;
  case 'doctor': doctor(); break;
  default:
    process.stdout.write(readFileSync(new URL(import.meta.url), 'utf8').split('\n').slice(1, 24).map((l) => l.replace(/^\/\/ ?/, '')).join('\n') + '\n');
    process.exit(!cmd || cmd === '--help' || cmd === '-h' ? 0 : 2);
}

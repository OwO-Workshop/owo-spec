#!/usr/bin/env node
/**
 * Unit, static CSS invariant, and adversarial fuzzing tests for ui-kit/owo-ui.js & ui-kit/owo-ui.css.
 * Zero external dependencies — runs under stock Node.js (strict-CSP DOM mock).
 */

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');
const UI_JS_PATH = path.join(REPO_ROOT, 'ui-kit', 'owo-ui.js');
const UI_CSS_PATH = path.join(REPO_ROOT, 'ui-kit', 'owo-ui.css');
const MANIFEST_PATH = path.join(REPO_ROOT, 'assets', 'product-icons', 'manifest.json');

// Minimal strict-CSP DOM harness (no innerHTML support — throws if anything tries to use it).
function createMockEnv(locationOverride) {
  class MockElement {
    constructor(tagName, doc) {
      this.tagName = String(tagName).toUpperCase();
      this._doc = doc;
      this.children = [];
      this.parentNode = null;
      this.attributes = new Map();
      this.dataset = {};
      this.listeners = new Map();
      this._textContent = '';
      this.type = '';
      this.id = '';
    }
    get className() {
      return this.attributes.get('class') || '';
    }
    set className(val) {
      this.attributes.set('class', String(val));
    }
    get textContent() {
      if (this.children.length === 0) return this._textContent;
      return this._textContent + this.children.map((c) => c.textContent).join('');
    }
    set textContent(val) {
      this._textContent = String(val);
      this.children = [];
    }
    get innerHTML() {
      throw new Error('CSP violation: innerHTML read disallowed');
    }
    set innerHTML(_val) {
      throw new Error('CSP violation: innerHTML write disallowed');
    }
    get style() {
      throw new Error('CSP violation: inline style attribute disallowed');
    }
    setAttribute(name, value) {
      const k = String(name);
      if (k.toLowerCase() === 'style' || k.toLowerCase().startsWith('on')) {
        throw new Error(`CSP violation: disallowed attribute ${k}`);
      }
      const v = String(value);
      this.attributes.set(k, v);
      if (k === 'id') this.id = v;
      if (k.startsWith('data-')) {
        const camel = k.slice(5).replace(/-([a-z])/g, (_, ch) => ch.toUpperCase());
        this.dataset[camel] = v;
      }
    }
    getAttribute(name) {
      const k = String(name);
      return this.attributes.has(k) ? this.attributes.get(k) : null;
    }
    removeAttribute(name) {
      const k = String(name);
      this.attributes.delete(k);
      if (k.startsWith('data-')) {
        const camel = k.slice(5).replace(/-([a-z])/g, (_, ch) => ch.toUpperCase());
        delete this.dataset[camel];
      }
    }
    hasAttribute(name) {
      return this.attributes.has(String(name));
    }
    appendChild(child) {
      if (child.parentNode) child.remove();
      child.parentNode = this;
      this.children.push(child);
      return child;
    }
    removeChild(child) {
      const idx = this.children.indexOf(child);
      if (idx >= 0) {
        this.children.splice(idx, 1);
        child.parentNode = null;
      }
      return child;
    }
    remove() {
      if (this.parentNode) {
        this.parentNode.removeChild(this);
      }
    }
    get firstElementChild() {
      return this.children[0] || null;
    }
    matches(selector) {
      if (selector.startsWith('.')) {
        const cls = selector.slice(1);
        return this.className.split(/\s+/).includes(cls);
      }
      if (selector.startsWith('meta[name="') && selector.endsWith('"]')) {
        const name = selector.slice(11, -2);
        return this.tagName === 'META' && this.getAttribute('name') === name;
      }
      return this.tagName.toLowerCase() === selector.toLowerCase();
    }
    querySelector(selector) {
      for (const child of this.children) {
        if (child.matches(selector)) return child;
        const found = child.querySelector(selector);
        if (found) return found;
      }
      return null;
    }
    querySelectorAll(selector) {
      const out = [];
      for (const child of this.children) {
        if (child.matches(selector)) out.push(child);
        out.push(...child.querySelectorAll(selector));
      }
      return out;
    }
    addEventListener(type, fn) {
      if (!this.listeners.has(type)) this.listeners.set(type, new Set());
      this.listeners.get(type).add(fn);
    }
    removeEventListener(type, fn) {
      const set = this.listeners.get(type);
      if (set) set.delete(fn);
    }
    dispatchEvent(event) {
      const set = this.listeners.get(event.type);
      if (set) {
        for (const fn of [...set]) fn(event);
      }
      return true;
    }
    click() {
      this.dispatchEvent({ type: 'click', target: this });
    }
    focus() {
      this._doc.activeElement = this;
    }
  }

  const doc = {
    documentElement: null,
    head: null,
    body: null,
    activeElement: null,
    listeners: new Map(),
    createElement(tag) {
      return new MockElement(tag, doc);
    },
    querySelector(sel) {
      return doc.documentElement.querySelector(sel);
    },
    querySelectorAll(sel) {
      return doc.documentElement.querySelectorAll(sel);
    },
    addEventListener(type, fn) {
      if (!this.listeners.has(type)) this.listeners.set(type, new Set());
      this.listeners.get(type).add(fn);
    },
    removeEventListener(type, fn) {
      const set = this.listeners.get(type);
      if (set) set.delete(fn);
    },
    dispatchEvent(event) {
      const set = this.listeners.get(event.type);
      if (set) {
        for (const fn of [...set]) fn(event);
      }
      return true;
    },
  };

  doc.documentElement = new MockElement('html', doc);
  doc.head = new MockElement('head', doc);
  doc.body = new MockElement('body', doc);
  doc.documentElement.appendChild(doc.head);
  doc.documentElement.appendChild(doc.body);

  class MockCustomEvent {
    constructor(type, init = {}) {
      this.type = type;
      this.detail = init.detail;
    }
  }

  const sandbox = {
    document: doc,
    Element: MockElement,
    CustomEvent: MockCustomEvent,
    URLSearchParams,
    location: Object.assign({ protocol: 'owo-ui:', hostname: '', search: '' }, locationOverride || {}),
    setTimeout,
    clearTimeout,
    console,
  };
  sandbox.globalThis = sandbox;
  sandbox.window = sandbox;

  const code = fs.readFileSync(UI_JS_PATH, 'utf8');
  vm.runInNewContext(code, sandbox, { filename: 'owo-ui.js' });
  return { OwOUI: sandbox.OwOUI, doc, MockElement };
}

let passed = 0;
function test(name, fn) {
  try {
    fn();
    passed += 1;
    console.log(`PASS: ${name}`);
  } catch (err) {
    console.error(`FAIL: ${name}\n  ${err.stack || err.message}`);
    process.exitCode = 1;
  }
}

async function testAsync(name, fn) {
  try {
    await fn();
    passed += 1;
    console.log(`PASS: ${name}`);
  } catch (err) {
    console.error(`FAIL: ${name}\n  ${err.stack || err.message}`);
    process.exitCode = 1;
  }
}

const manifest = JSON.parse(fs.readFileSync(MANIFEST_PATH, 'utf8'));
const canonicalSlugs = manifest.icons.map((i) => i.slug);

// ---------- Tier 1: Unit Tests ----------

test('OwOUI.getTheme() returns normalized active theme and defaults to owo_brass', () => {
  const { OwOUI, doc } = createMockEnv();
  assert.equal(typeof OwOUI.getTheme, 'function');
  assert.equal(OwOUI.getTheme(), 'owo_brass');
  OwOUI.applyTheme('slate-light');
  assert.equal(OwOUI.getTheme(), 'slate_light');
  doc.documentElement.dataset.owoTheme = 'mono-dark';
  assert.equal(OwOUI.getTheme(), 'monochrome_dark');
});

test('OwOUI.syncEmbeddedMode() and OwOUI.isEmbedded() enforce [data-owo-embedded="true"] contract', () => {
  // 1. Auto-detects owo-ui:// transport
  const env1 = createMockEnv({ protocol: 'owo-ui:', hostname: '', search: '' });
  assert.equal(Object.isFrozen(env1.OwOUI), true);
  assert.equal(env1.OwOUI.isEmbedded(), false);
  let lastEvent = null;
  env1.doc.documentElement.addEventListener('owo:embedded-change', (ev) => {
    lastEvent = ev.detail;
  });
  assert.equal(env1.OwOUI.syncEmbeddedMode(), true);
  assert.equal(env1.OwOUI.isEmbedded(), true);
  assert.equal(env1.doc.documentElement.getAttribute('data-owo-embedded'), 'true');
  assert.equal(lastEvent.embedded, true);

  // 2. Explicit force=false clears attribute even under owo-ui://
  assert.equal(env1.OwOUI.syncEmbeddedMode(false), false);
  assert.equal(env1.OwOUI.isEmbedded(), false);
  assert.equal(env1.doc.documentElement.hasAttribute('data-owo-embedded'), false);
  assert.equal(lastEvent.embedded, false);

  // 3. Loopback standalone stays non-embedded unless ?embedded=1 or ?embedded=true
  const env2 = createMockEnv({ protocol: 'http:', hostname: '127.0.0.1', search: '' });
  assert.equal(env2.OwOUI.syncEmbeddedMode(), false);
  assert.equal(env2.OwOUI.isEmbedded(), false);

  const env3 = createMockEnv({ protocol: 'http:', hostname: '127.0.0.1', search: '?embedded=1' });
  assert.equal(env3.OwOUI.syncEmbeddedMode(), true);
  assert.equal(env3.OwOUI.isEmbedded(), true);

  const env4 = createMockEnv({ protocol: 'http:', hostname: '127.0.0.1', search: '?embedded=true' });
  assert.equal(env4.OwOUI.syncEmbeddedMode(), true);
  assert.equal(env4.OwOUI.isEmbedded(), true);
});

test('Adversarial: syncEmbeddedMode() ignores spoofed non-boolean args & invalid query values, applyTheme() stays allowlisted', () => {
  const { OwOUI, doc } = createMockEnv({ protocol: 'http:', hostname: '127.0.0.1', search: '?embedded=<script>' });
  for (const bad of ['true', '1', {}, ['true'], 1, '<img src=x>']) {
    assert.equal(OwOUI.syncEmbeddedMode(bad), false);
    assert.equal(OwOUI.isEmbedded(), false);
    assert.equal(doc.documentElement.hasAttribute('data-owo-embedded'), false);
  }
  // Host-injected non-"true" attribute does not count as embedded
  doc.documentElement.setAttribute('data-owo-embedded', '1');
  assert.equal(OwOUI.isEmbedded(), false);
  // Allowlisted applyTheme rejects arbitrary payloads and falls back to owo_brass
  assert.equal(OwOUI.applyTheme('evil" onclick="alert(1)'), 'owo_brass');
  assert.equal(doc.documentElement.dataset.owoTheme, 'owo_brass');
});

test('OwOUI.mountProductBadge() accepts all 15 canonical slugs from manifest.json', () => {
  assert.equal(canonicalSlugs.length, 15);
  for (const entry of manifest.icons) {
    const { OwOUI, doc } = createMockEnv();
    const actions = doc.createElement('div');
    actions.className = 'owo-topbar-actions';
    doc.body.appendChild(actions);

    const handle = OwOUI.mountProductBadge({
      slug: entry.slug,
      name: entry.name,
      state: 'idle',
      meta: 'v1.0',
    });
    assert.ok(handle && handle.element, `expected handle for ${entry.slug}`);
    assert.equal(typeof handle.setState, 'function');
    assert.equal(handle.element.parentNode, actions);
    assert.equal(handle.element.className, 'owo-product-badge');
    assert.equal(handle.element.getAttribute('data-owo-state'), 'idle');

    const img = handle.element.querySelector('.owo-product-badge-icon');
    assert.ok(img, 'missing icon img');
    assert.equal(img.tagName, 'IMG');
    assert.equal(img.getAttribute('alt'), '');
    assert.equal(img.getAttribute('decoding'), 'async');
    assert.ok(img.getAttribute('src').endsWith(`/${entry.slug}.svg`));

    const title = handle.element.querySelector('.owo-product-badge-title');
    assert.ok(title);
    assert.equal(title.textContent, entry.name);

    const meta = handle.element.querySelector('.owo-product-badge-meta');
    assert.ok(meta);
    assert.equal(meta.textContent, 'v1.0');

    const dot = handle.element.querySelector('.owo-product-badge-dot');
    assert.ok(dot);
  }
});

test('OwOUI.mountProductBadge() setState() toggles all 6 canonical states and hides on null/empty', () => {
  const { OwOUI, doc } = createMockEnv();
  const container = doc.createElement('div');
  doc.body.appendChild(container);

  const handle = OwOUI.mountProductBadge({
    slug: 'owo-control',
    name: 'OwO Control',
    container,
  });
  assert.equal(handle.element.hasAttribute('data-owo-state'), false);

  for (const state of ['idle', 'thinking', 'working', 'happy', 'alert', 'sleeping']) {
    handle.setState(state);
    assert.equal(handle.element.getAttribute('data-owo-state'), state);
  }

  handle.setState(null);
  assert.equal(handle.element.hasAttribute('data-owo-state'), false);

  // Invalid state fails closed (clears state attribute rather than injecting bogus value)
  handle.setState('idle');
  handle.setState('bogus-state');
  assert.equal(handle.element.hasAttribute('data-owo-state'), false);
});

test('OwOUI.toast() caps .owo-toast-region at 4 simultaneous toasts, evicting oldest', () => {
  const { OwOUI, doc } = createMockEnv();
  const dismissers = [];
  try {
    for (let i = 1; i <= 6; i += 1) {
      dismissers.push(OwOUI.toast(`msg-${i}`, 'ok', 60_000));
    }
    const region = doc.querySelector('.owo-toast-region');
    assert.ok(region);
    assert.equal(region.children.length, 4);
    assert.deepEqual(
      region.children.map((el) => el.textContent),
      ['msg-3', 'msg-4', 'msg-5', 'msg-6']
    );
  } finally {
    for (const d of dismissers) {
      if (typeof d === 'function') d();
    }
  }
});

await testAsync('OwOUI.confirmApproval() wires aria-labelledby, supports modal: true, and restores focus', async () => {
  const { OwOUI, doc } = createMockEnv();
  const trigger = doc.createElement('button');
  doc.body.appendChild(trigger);
  trigger.focus();
  assert.equal(doc.activeElement, trigger);

  const promise = OwOUI.confirmApproval({
    title: 'Flash firmware',
    summary: 'Write signed image to device',
    modal: true,
  });

  const backdrop = doc.querySelector('.owo-modal-backdrop');
  assert.ok(backdrop, 'expected .owo-modal-backdrop when modal: true');

  const dialog = doc.querySelector('.owo-approval');
  assert.ok(dialog);
  assert.equal(dialog.getAttribute('role'), 'dialog');
  assert.equal(dialog.getAttribute('aria-modal'), 'true');
  const labelledBy = dialog.getAttribute('aria-labelledby');
  assert.ok(labelledBy && labelledBy.length > 0, 'expected non-empty aria-labelledby');
  const heading = dialog.querySelector('h3');
  assert.equal(heading.getAttribute('id'), labelledBy);

  // Escape closes and restores focus to trigger
  doc.dispatchEvent({ type: 'keydown', key: 'Escape' });
  const result = await promise;
  assert.equal(result, false);
  assert.equal(doc.querySelector('.owo-modal-backdrop'), null);
  assert.equal(doc.activeElement, trigger);
});

await testAsync('OwOUI.bindHoldAction() requires >= 800ms pointer hold and cancels cleanly on early release/leave/blur', async () => {
  const { OwOUI, doc } = createMockEnv();
  assert.equal(typeof OwOUI.bindHoldAction, 'function');

  const btn = doc.createElement('button');
  btn.className = 'owo-btn owo-btn-danger';
  btn.textContent = 'Delete Preset';
  doc.body.appendChild(btn);

  let confirmed = 0;
  let started = 0;
  let cancelled = 0;

  // Passing durationMs < 800 must clamp up to 800ms floor
  const handle = OwOUI.bindHoldAction(btn, () => { confirmed += 1; }, {
    durationMs: 100,
    onStart: () => { started += 1; },
    onCancel: () => { cancelled += 1; },
  });
  assert.equal(handle.durationMs, 800);
  assert.ok(btn.className.split(/\s+/).includes('owo-hold-btn'));
  assert.equal(btn.getAttribute('data-owo-hold-duration'), '800');

  // Single click never confirms
  let clickDefaultPrevented = false;
  btn.dispatchEvent({
    type: 'click',
    target: btn,
    preventDefault() { clickDefaultPrevented = true; },
    stopPropagation() {},
  });
  assert.equal(clickDefaultPrevented, true);
  assert.equal(confirmed, 0);

  // Non-primary mouse button ignored
  btn.dispatchEvent({ type: 'pointerdown', button: 2, pointerId: 1 });
  assert.equal(handle.isHolding(), false);
  assert.equal(started, 0);

  // Early pointerup cancels with zero side effects
  btn.dispatchEvent({ type: 'pointerdown', button: 0, pointerId: 1 });
  assert.equal(handle.isHolding(), true);
  assert.equal(btn.getAttribute('data-owo-holding'), 'true');
  assert.equal(started, 1);
  btn.dispatchEvent({ type: 'pointerup', pointerId: 1 });
  assert.equal(handle.isHolding(), false);
  assert.equal(btn.hasAttribute('data-owo-holding'), false);
  assert.equal(cancelled, 1);
  assert.equal(confirmed, 0);

  // pointerleave cancels
  btn.dispatchEvent({ type: 'pointerdown', button: 0, pointerId: 2 });
  btn.dispatchEvent({ type: 'pointerleave', pointerId: 2 });
  assert.equal(handle.isHolding(), false);
  assert.equal(cancelled, 2);

  // blur cancels
  btn.dispatchEvent({ type: 'pointerdown', button: 0, pointerId: 3 });
  btn.dispatchEvent({ type: 'blur' });
  assert.equal(handle.isHolding(), false);
  assert.equal(cancelled, 3);

  // pointercancel cancels
  btn.dispatchEvent({ type: 'pointerdown', button: 0, pointerId: 4 });
  btn.dispatchEvent({ type: 'pointercancel', pointerId: 4 });
  assert.equal(handle.isHolding(), false);
  assert.equal(cancelled, 4);

  // Full >= 800ms hold confirms exactly once
  let holdEventDetail = null;
  btn.addEventListener('owo:hold-confirm', (ev) => { holdEventDetail = ev.detail; });
  btn.dispatchEvent({ type: 'pointerdown', button: 0, pointerId: 5 });
  await new Promise((r) => setTimeout(r, 860));
  assert.equal(confirmed, 1);
  assert.equal(handle.isHolding(), false);
  assert.equal(btn.hasAttribute('data-owo-holding'), false);
  assert.equal(btn.getAttribute('data-owo-hold-confirmed'), 'true');
  assert.equal(holdEventDetail && holdEventDetail.durationMs, 800);

  // Releasing pointer after confirm does not fire onCancel or re-confirm
  btn.dispatchEvent({ type: 'pointerup', pointerId: 5 });
  assert.equal(cancelled, 4);
  assert.equal(confirmed, 1);

  handle.destroy();
});

await testAsync('OwOUI.bindHoldAction() supports keyboard Space/Enter hold, Escape cancel, disabled guard, and destroy()', async () => {
  const { OwOUI, doc } = createMockEnv();
  const btn = doc.createElement('button');
  btn.className = 'owo-btn owo-btn-danger';
  doc.body.appendChild(btn);

  let confirmed = 0;
  let cancelled = 0;
  const handle = OwOUI.bindHoldAction(btn, () => { confirmed += 1; }, {
    onCancel: () => { cancelled += 1; },
  });

  // Space hold cancelled by Escape
  let prevented = false;
  btn.dispatchEvent({ type: 'keydown', key: ' ', repeat: false, preventDefault() { prevented = true; } });
  assert.equal(prevented, true);
  assert.equal(handle.isHolding(), true);
  btn.dispatchEvent({ type: 'keydown', key: ' ', repeat: true, preventDefault() {} });
  assert.equal(handle.isHolding(), true);
  btn.dispatchEvent({ type: 'keydown', key: 'Escape' });
  assert.equal(handle.isHolding(), false);
  assert.equal(cancelled, 1);
  assert.equal(confirmed, 0);

  // Disabled button ignores hold attempts
  btn.setAttribute('disabled', '');
  btn.dispatchEvent({ type: 'keydown', key: 'Enter', repeat: false, preventDefault() {} });
  assert.equal(handle.isHolding(), false);
  btn.removeAttribute('disabled');

  // Full Enter hold confirms
  btn.dispatchEvent({ type: 'keydown', key: 'Enter', repeat: false, preventDefault() {} });
  await new Promise((r) => setTimeout(r, 860));
  assert.equal(confirmed, 1);
  assert.equal(handle.isHolding(), false);

  // destroy() detaches listeners cleanly
  handle.destroy();
  btn.dispatchEvent({ type: 'pointerdown', button: 0, pointerId: 9 });
  assert.equal(handle.isHolding(), false);
});

test('Fuzz: bindHoldAction() fails closed on invalid element or callback', () => {
  const { OwOUI, doc } = createMockEnv();
  const btn = doc.createElement('button');
  assert.throws(() => OwOUI.bindHoldAction(null, () => {}), /Element/i);
  assert.throws(() => OwOUI.bindHoldAction({}, () => {}), /Element/i);
  assert.throws(() => OwOUI.bindHoldAction(btn, null), /onConfirm/i);
  assert.throws(() => OwOUI.bindHoldAction(btn, 'alert(1)'), /onConfirm/i);
});

// ---------- Tier 4: Adversarial Fuzzing (Strict-CSP Fail-Closed) ----------

test('Fuzz: mountProductBadge() rejects unknown, traversal, and prototype-pollution slugs', () => {
  const { OwOUI, doc } = createMockEnv();
  const container = doc.createElement('div');
  doc.body.appendChild(container);

  const badSlugs = [
    '',
    'owo-unknown',
    '../etc/passwd',
    'owo-control/../../evil',
    'owo-control?x=1',
    'owo-control#frag',
    '__proto__',
    'constructor',
    'toString',
    '<img onerror=alert(1)>',
    null,
    123,
  ];
  for (const slug of badSlugs) {
    assert.throws(
      () => OwOUI.mountProductBadge({ slug, name: 'OwO Control', container }),
      /slug/i,
      `expected slug rejection for ${JSON.stringify(slug)}`
    );
  }
  assert.equal(container.children.length, 0);
});

test('Fuzz: mountProductBadge() rejects external, protocol-relative, javascript:, and traversal iconBase', () => {
  const { OwOUI, doc } = createMockEnv();
  const container = doc.createElement('div');
  doc.body.appendChild(container);

  const badBases = [
    'https://evil.example/icons',
    'http://127.0.0.1:9999/icons',
    '//evil.example/icons',
    '\\\\evil.example/icons',
    '/icons?redirect=1',
    '/icons#frag',
    'javascript:alert(1)',
    'data:image/svg+xml,<svg/>',
    '../../../etc/passwd',
    '/icons\r\nX-Injected: 1',
    '/icons\0null',
  ];
  for (const iconBase of badBases) {
    assert.throws(
      () => OwOUI.mountProductBadge({ slug: 'owo-control', name: 'OwO Control', iconBase, container }),
      /iconBase/i,
      `expected iconBase rejection for ${JSON.stringify(iconBase)}`
    );
  }
  // Root iconBase '/' is valid and resolves to /<slug>.svg
  const rootHandle = OwOUI.mountProductBadge({
    slug: 'owo-control',
    name: 'OwO Control',
    iconBase: '/',
    container,
  });
  assert.equal(rootHandle.element.querySelector('.owo-product-badge-icon').getAttribute('src'), '/owo-control.svg');
  rootHandle.element.remove();
  assert.equal(container.children.length, 0);
});

test('Fuzz: mountProductBadge() rejects bare "OwO" / "owo" names and treats XSS payloads as literal text', () => {
  const { OwOUI, doc } = createMockEnv();
  const container = doc.createElement('div');
  doc.body.appendChild(container);

  for (const bare of ['OwO', 'owo', '  OwO  ', 'OWO', '', '   ']) {
    assert.throws(
      () => OwOUI.mountProductBadge({ slug: 'owo-control', name: bare, container }),
      /name/i,
      `expected bare/empty name rejection for ${JSON.stringify(bare)}`
    );
  }

  const xss = '<img src=x onerror=alert(1)>';
  const handle = OwOUI.mountProductBadge({
    slug: 'owo-control',
    name: `OwO Control ${xss}`,
    meta: xss,
    state: '<script>alert(1)</script>',
    container,
  });
  assert.equal(handle.element.querySelector('.owo-product-badge-title').textContent, `OwO Control ${xss}`);
  assert.equal(handle.element.querySelector('.owo-product-badge-meta').textContent, xss);
  assert.equal(handle.element.hasAttribute('data-owo-state'), false);
  // Only the canonical badge img exists; zero injected img/script nodes
  assert.equal(handle.element.querySelectorAll('img').length, 1);
  assert.equal(handle.element.querySelectorAll('script').length, 0);
});

// ---------- Tier 2: Static CSS Invariants ----------

test('Static CSS: zero font-size below 11.5px, zero outline: none on :focus*, zero overflow: hidden on .owo-card', () => {
  const css = fs.readFileSync(UI_CSS_PATH, 'utf8');

  // 1. Check all px font-size declarations >= 11.5px
  const fontRe = /font-size\s*:\s*([0-9.]+)px/gi;
  let m;
  while ((m = fontRe.exec(css)) !== null) {
    const px = Number.parseFloat(m[1]);
    assert.ok(px >= 11.5, `font-size below 11.5px floor: ${m[0]}`);
  }

  // 2. Check no outline: none or outline: 0 inside any :focus or :focus-visible rule
  const ruleRe = /([^{}]+)\{([^{}]+)\}/g;
  while ((m = ruleRe.exec(css)) !== null) {
    const selector = m[1].trim();
    const body = m[2];
    if (/:focus/.test(selector)) {
      assert.ok(
        !/outline\s*:\s*(none|0)\b/i.test(body),
        `disallowed outline: none on focus rule: ${selector}`
      );
    }
    if (/^\.owo-card\s*$/.test(selector)) {
      assert.ok(
        !/overflow\s*:\s*hidden\b/i.test(body),
        'disallowed overflow: hidden on .owo-card'
      );
    }
  }

  // 3. Required primitives & classes present
  for (const required of [
    '--owo-subnav-height: 32px',
    'html[data-owo-embedded="true"]',
    'html[data-owo-embedded="true"] .owo-topbar',
    'html[data-owo-embedded="true"] .owo-sidebar',
    'html[data-owo-embedded="true"] .owo-subnav',
    'html[data-owo-embedded="true"] .owo-tabs',
    '--canvas-bg:',
    '--accent:',
    '--accent-border:',
    '.owo-product-badge',
    '.owo-product-badge-icon',
    '.owo-product-badge-title',
    '.owo-product-badge-meta',
    '.owo-product-badge-dot',
    '.owo-shell--app',
    '.owo-shell--no-sidebar',
    '.owo-main--narrow',
    '.owo-main--fluid',
    '.owo-split',
    '.owo-split--equal',
    '.owo-split--3col',
    '.owo-inspector',
    '.owo-inspector-section',
    '.owo-kv-list',
    '.owo-kv-row',
    '.owo-kv-key',
    '.owo-kv-val',
    '.owo-empty',
    '.owo-empty-title',
    '.owo-empty-desc',
    '.owo-table-wrap',
    '.owo-table',
    '.owo-banner',
    '.owo-banner--ok',
    '.owo-banner--warn',
    '.owo-banner--error',
    '.owo-select--inline',
    '.owo-textarea--mono',
    '.owo-modal-backdrop',
    '.owo-hold-btn',
    '.owo-hold-btn::before',
    '.owo-hold-btn[data-owo-holding="true"]',
    'prefers-reduced-motion',
  ]) {
    assert.ok(css.includes(required), `missing required CSS selector/feature: ${required}`);
  }
});

if (!process.exitCode) {
  console.log(`\nOK: all ${passed} ui-kit unit, static-CSS, and adversarial fuzz tests passed.`);
}

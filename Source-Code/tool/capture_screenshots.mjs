// Captures Cookiva web screenshots with headless Chrome over the DevTools
// Protocol. No third-party packages are required (Node 22+ built-ins only).
//
// Usage (from Source-Code/):
//   1. flutter build web --release
//   2. python -m http.server 8088 --directory build/web
//   3. node tool/capture_screenshots.mjs
//
// Environment overrides:
//   APP_URL      URL of the running web build (default http://127.0.0.1:8088/)
//   OUT_DIR      screenshot output folder (default ../assets/screenshots)
//   FRAMES_DIR   debug frames folder (default temp folder)
//   CHROME_PATH  Chrome executable
//   CDP_PORT     remote debugging port (default 9223)
//   CAPTURE_ONLY comma separated step names to run, e.g. "home,explore" or
//                "phase8" (Phase 8 flow: cooking, planner, shopping,
//                heritage and sharing screens; uses the semantics tree)
//   FRAMES_ONLY  set to "1" to only record splash frames for inspection

import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '..');

const CHROME_PATH =
  process.env.CHROME_PATH ||
  'C:/Program Files/Google/Chrome/Application/chrome.exe';
const APP_URL = process.env.APP_URL || 'http://127.0.0.1:8088/';
const OUT_DIR = path.resolve(root, process.env.OUT_DIR || '../assets/screenshots');
const FRAMES_DIR = path.resolve(
  process.env.FRAMES_DIR ||
    path.join(os.tmpdir(), 'opencode', 'cookiva_frames'),
);
const CDP_PORT = Number(process.env.CDP_PORT || 9223);
const VIEWPORT = { width: 412, height: 915, scale: 2 };

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

class Cdp {
  constructor(ws) {
    this.ws = ws;
    this.nextId = 1;
    this.pending = new Map();
    this.waiters = new Map();
    ws.addEventListener('message', (event) => {
      const msg = JSON.parse(event.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(`${msg.error.message} (${msg.error.code})`));
        else resolve(msg.result);
        return;
      }
      if (msg.method && this.waiters.has(msg.method)) {
        for (const resolve of this.waiters.get(msg.method)) resolve(msg.params);
        this.waiters.delete(msg.method);
      }
    });
  }

  send(method, params = {}) {
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }

  waitFor(method, timeoutMs = 30000) {
    return new Promise((resolve, reject) => {
      const timer = setTimeout(
        () => reject(new Error(`Timed out waiting for ${method}`)),
        timeoutMs,
      );
      const list = this.waiters.get(method) || [];
      list.push((params) => {
        clearTimeout(timer);
        resolve(params);
      });
      this.waiters.set(method, list);
    });
  }
}

async function waitForJson(url, attempts = 80) {
  for (let i = 0; i < attempts; i++) {
    try {
      const res = await fetch(url);
      if (res.ok) return await res.json();
    } catch {
      // Chrome is still starting.
    }
    await sleep(250);
  }
  throw new Error(`DevTools endpoint not reachable: ${url}`);
}

async function main() {
  const framesOnly = process.env.FRAMES_ONLY === '1';
  const only = (process.env.CAPTURE_ONLY || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const shouldRun = (name) => only.length === 0 || only.includes(name);

  fs.mkdirSync(FRAMES_DIR, { recursive: true });
  for (const file of fs.readdirSync(FRAMES_DIR)) {
    if (file.endsWith('.png')) fs.rmSync(path.join(FRAMES_DIR, file));
  }
  fs.mkdirSync(OUT_DIR, { recursive: true });

  const profileDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cookiva-chrome-'));
  const chrome = spawn(
    CHROME_PATH,
    [
      '--headless=new',
      `--remote-debugging-port=${CDP_PORT}`,
      `--user-data-dir=${profileDir}`,
      '--no-first-run',
      '--no-default-browser-check',
      '--disable-extensions',
      '--hide-scrollbars',
      '--mute-audio',
      '--disable-background-networking',
      '--disable-features=Translate,MediaRouter,OptimizationHints',
      '--use-angle=swiftshader',
      '--enable-unsafe-swiftshader',
      '--force-color-profile=srgb',
      `--window-size=${VIEWPORT.width},${VIEWPORT.height}`,
      'about:blank',
    ],
    { stdio: 'ignore' },
  );

  let ws;
  let exitCode = 0;
  try {
    await waitForJson(`http://127.0.0.1:${CDP_PORT}/json/version`);
    const targetRes = await fetch(
      `http://127.0.0.1:${CDP_PORT}/json/new?about:blank`,
      { method: 'PUT' },
    );
    const target = await targetRes.json();

    ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve, reject) => {
      ws.addEventListener('open', resolve, { once: true });
      ws.addEventListener('error', reject, { once: true });
    });
    const cdp = new Cdp(ws);

    await cdp.send('Page.enable');
    await cdp.send('Runtime.enable');
    await cdp.send('Emulation.setDeviceMetricsOverride', {
      width: VIEWPORT.width,
      height: VIEWPORT.height,
      deviceScaleFactor: VIEWPORT.scale,
      mobile: true,
    });
    await cdp.send('Emulation.setEmulatedMedia', {
      features: [{ name: 'prefers-color-scheme', value: 'light' }],
    });

    const snap = async (filePath) => {
      const { data } = await cdp.send('Page.captureScreenshot', {
        format: 'png',
        fromSurface: true,
      });
      fs.mkdirSync(path.dirname(filePath), { recursive: true });
      fs.writeFileSync(filePath, Buffer.from(data, 'base64'));
      console.log(`saved ${filePath}`);
    };
    const frame = (name) => snap(path.join(FRAMES_DIR, `${name}.png`));
    const output = (name) => snap(path.join(OUT_DIR, name));
    const click = async (x, y, wait = 900) => {
      await cdp.send('Input.dispatchMouseEvent', {
        type: 'mouseMoved',
        x,
        y,
      });
      await cdp.send('Input.dispatchMouseEvent', {
        type: 'mousePressed',
        x,
        y,
        button: 'left',
        clickCount: 1,
      });
      await cdp.send('Input.dispatchMouseEvent', {
        type: 'mouseReleased',
        x,
        y,
        button: 'left',
        clickCount: 1,
      });
      await sleep(wait);
    };
    const parkMouse = async () => {
      await cdp.send('Input.dispatchMouseEvent', {
        type: 'mouseMoved',
        x: 2,
        y: 2,
      });
      await sleep(150);
    };
    const wheel = async (x, y, deltaY, wait = 700) => {
      await cdp.send('Input.dispatchMouseEvent', {
        type: 'mouseWheel',
        x,
        y,
        deltaX: 0,
        deltaY,
      });
      await sleep(wait);
    };

    // Phase 8 helpers: enable Flutter's semantics tree, look controls up by
    // their visible label/text and click their on-screen centre. This keeps
    // the newer flow stable when layout spacing changes.
    const evalJs = async (expression) => {
      const result = await cdp.send('Runtime.evaluate', {
        expression,
        returnByValue: true,
        awaitPromise: true,
      });
      if (result.exceptionDetails) {
        throw new Error(JSON.stringify(result.exceptionDetails));
      }
      return result.result.value;
    };
    const enableSemantics = async () => {
      await evalJs(`(() => {
        const placeholder = document.querySelector('flt-semantics-placeholder');
        if (placeholder) placeholder.click();
        return !!placeholder;
      })()`);
      await sleep(1200);
    };
    const readSemantics = async () =>
      evalJs(`(() => {
        const out = [];
        for (const el of document.querySelectorAll('flt-semantics')) {
          const rect = el.getBoundingClientRect();
          if (rect.width < 4 || rect.height < 4) continue;
          const label = (el.getAttribute('aria-label') || '').trim();
          const role = el.getAttribute('role') || '';
          const text = [...el.childNodes]
            .filter((node) => node.nodeType === 3)
            .map((node) => node.textContent)
            .join('')
            .trim();
          if (!label && !text) continue;
          out.push({
            label,
            text,
            role,
            x: rect.x + rect.width / 2,
            y: rect.y + rect.height / 2,
            w: rect.width,
            h: rect.height,
          });
        }
        return out;
      })()`);
    const clickSemantics = async (
      target,
      { role = null, exact = false, wait = 1200, tapCount = 1 } = {},
    ) => {
      const needle = target.toLowerCase();
      let match;
      for (let attempt = 0; attempt < 10; attempt++) {
        const nodes = await readSemantics();
        const visible = nodes.filter(
          (node) =>
            node.x >= 0 &&
            node.x <= VIEWPORT.width &&
            node.y >= 0 &&
            node.y <= VIEWPORT.height &&
            node.w >= 16 &&
            node.h >= 16 &&
            (!role || node.role === role),
        );
        const matches = visible.filter((node) => {
          const candidates = [node.label, node.text].filter(Boolean);
          return candidates.some((value) => {
            const lowered = value.toLowerCase();
            if (exact) return lowered === needle;
            return lowered.includes(needle);
          });
        });
        matches.sort((a, b) => a.y - b.y || a.x - b.x);
        match = matches[0];
        if (match) break;
        await sleep(350);
      }
      if (!match) {
        const nodes = await readSemantics();
        const visible = nodes
          .filter(
            (node) =>
              node.x >= 0 &&
              node.x <= VIEWPORT.width &&
              node.y >= 0 &&
              node.y <= VIEWPORT.height,
          )
          .map((node) => `${node.role || '-'}: ${node.label || node.text}`)
          .slice(0, 40);
        throw new Error(
          `Semantics control not found: "${target}" (${role || 'any'}). ` +
            `Visible:\n${visible.join('\n')}`,
        );
      }
      for (let i = 0; i < tapCount; i++) {
        await click(match.x, match.y, wait);
      }
    };

    const navY = VIEWPORT.height - 36;
    const navX = (index) => ((index + 0.5) * VIEWPORT.width) / 5;
    const NAV = {
      home: navX(0),
      explore: navX(1),
      categories: navX(2),
      favourites: navX(3),
      settings: navX(4),
    };

    console.log(`navigating to ${APP_URL}`);
    const loaded = cdp.waitFor('Page.loadEventFired');
    await cdp.send('Page.navigate', { url: APP_URL });
    await loaded;

    // Record splash frames for the first few seconds after load.
    const started = Date.now();
    for (let i = 0; i < 50; i++) {
      await frame(`splash_${String(i).padStart(2, '0')}`);
      await sleep(120);
    }
    console.log(`splash frames captured over ${Date.now() - started} ms`);
    if (framesOnly) return;

    // Wait for the splash timer (1.8 s) plus transition to settle on Home.
    await sleep(4500);
    await parkMouse();

    if (shouldRun('home')) {
      await output('02-home.png');
    }

    if (shouldRun('explore')) {
      await frame('before_explore');
      await click(NAV.explore, navY, 1400);
      await parkMouse();
      await output('03-explore.png');
    }

    if (shouldRun('details')) {
      await frame('explore_grid_probe');
      // First recipe card in the two-column Explore grid.
      await click(107, 600, 1800);
      await parkMouse();
      await output('04-recipe-details.png');
    }

    if (shouldRun('favourites')) {
      await frame('details_before_heart');
      // App-bar favourite button (top right), then back (top left).
      await click(VIEWPORT.width - 36, 28, 900);
      await frame('details_after_heart');
      await click(32, 28, 1400);
      await frame('after_details_back');
      await click(NAV.favourites, navY, 1400);
      await parkMouse();
      await output('05-favourites.png');
    }

    if (shouldRun('settings')) {
      await frame('before_settings');
      await click(NAV.settings, navY, 1400);
      await parkMouse();
      await output('06-settings.png');
    }

    if (shouldRun('phase8')) {
      await enableSemantics();
      // Start from Home (also works when the earlier tab steps were skipped).
      await clickSemantics('Home', { role: 'tab', exact: true, wait: 1400 });
      await parkMouse();

      // Open the featured Masala Dosa details.
      await clickSemantics('Masala Dosa', { role: 'group', wait: 1700 });
      await frame('phase8_details');

      // Guided cooking: move to the timed step (step 5) and start its
      // suggested 3 minute timer so the countdown is visible.
      await clickSemantics('Start cooking', { role: 'button', wait: 1500 });
      for (let i = 0; i < 4; i++) {
        await clickSemantics('Next step', { role: 'button', wait: 800 });
      }
      await clickSemantics('Start suggested timer', { role: 'button', wait: 1400 });
      await parkMouse();
      await output('07-cooking-mode.png');
      await frame('phase8_cooking_running');

      // Back to details, plan the recipe for today's dinner, return Home.
      await clickSemantics('Back', { role: 'button', exact: true, wait: 1300 });
      await clickSemantics('Plan meal', { role: 'button', wait: 1100 });
      await frame('phase8_plan_sheet');
      await clickSemantics('Add to meal plan', { role: 'button', wait: 1500 });
      await clickSemantics('Back', { role: 'button', exact: true, wait: 1500 });
      await parkMouse();

      // Weekly meal planner with today's planned dinner.
      await clickSemantics('Meal planner', { role: 'button', wait: 1600 });
      await parkMouse();
      await output('08-meal-planner.png');
      await frame('phase8_planner');
      await clickSemantics('Back', { role: 'button', exact: true, wait: 1400 });

      // Shopping list auto-builds from the planned meal on first open.
      await clickSemantics('Shopping list', { role: 'button', wait: 1700 });
      await parkMouse();
      await output('09-shopping-list.png');
      await clickSemantics('Back', { role: 'button', exact: true, wait: 1400 });

      // Heritage stories index and the Delhi story detail.
      await clickSemantics('Heritage stories', { role: 'button', wait: 1500 });
      await parkMouse();
      await output('10-heritage-stories.png');
      await clickSemantics('Delhi', { role: 'button', wait: 1500 });
      await parkMouse();
      await output('11-heritage-story.png');
      await clickSemantics('Back', { role: 'button', exact: true, wait: 1100 });
      await clickSemantics('Back', { role: 'button', exact: true, wait: 1300 });

      // Share sheet with preview and Share / Copy actions.
      await clickSemantics('Masala Dosa', { role: 'group', wait: 1700 });
      await clickSemantics('Share', { role: 'button', exact: true, wait: 1300 });
      await parkMouse();
      await output('12-share-recipe.png');
      await frame('phase8_share');
    }

    console.log('done');
  } catch (error) {
    console.error(error);
    exitCode = 1;
  } finally {
    try {
      ws?.close();
    } catch {
      // ignore
    }
    chrome.kill();
    await sleep(400);
    try {
      fs.rmSync(profileDir, { recursive: true, force: true });
    } catch {
      // Chrome may still hold a file lock on Windows.
    }
  }
  process.exit(exitCode);
}

main();

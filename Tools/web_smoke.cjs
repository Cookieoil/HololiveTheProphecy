#!/usr/bin/env node
// Boot a Godot Web export in headless Chromium and fail unless the engine reaches its main loop.
//
//   node Tools/web_smoke.cjs <export-dir>
//
// Run from a directory whose node_modules carries playwright. The default Godot shell removes
// the #status overlay and keeps #canvas once the main loop starts, and leaves #status-notice
// text when it cannot; a MIME slip, missing COOP/COEP headers or an extension failure surfaces
// as a console, page or request error.
'use strict';

const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.json': 'application/json',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
};

function serve(root) {
  const base = path.resolve(root);
  const server = http.createServer((req, res) => {
    const rel = decodeURIComponent((req.url || '/').split('?')[0]).replace(/^\/+/, '') || 'index.html';
    const file = path.resolve(base, rel);
    if (!file.startsWith(base + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
      res.writeHead(404);
      res.end('not found');
      return;
    }
    res.writeHead(200, {
      'Content-Type': TYPES[path.extname(file).toLowerCase()] || 'application/octet-stream',
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Embedder-Policy': 'require-corp',
    });
    fs.createReadStream(file).pipe(res);
  });
  return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(server)));
}

async function main() {
  const dir = process.argv[2];
  if (!dir) throw new Error('usage: node Tools/web_smoke.cjs <export-dir>');
  const server = await serve(dir);
  const url = `http://127.0.0.1:${server.address().port}/index.html`;
  const browser = await chromium.launch({
    headless: true,
    args: ['--enable-unsafe-swiftshader', '--use-gl=angle', '--use-angle=swiftshader'],
  });
  const problems = [];
  let verdict = [];
  try {
    const page = await browser.newPage();
    page.on('pageerror', (err) => problems.push(`pageerror: ${err.message}`));
    page.on('console', (msg) => {
      if (msg.type() !== 'error') return;
      const text = msg.text().replace(/\u001b\[[0-9;]*m/g, '');
      // Mirror the Linux smoke: only engine ERROR/SCRIPT ERROR/Parse Error lines count, and the
      // desktop-only godotsteam extension's missing Web library is expected noise.
      if (!/^(SCRIPT ERROR|ERROR|Parse Error)/.test(text)) return;
      if (/godotsteam\.gdextension/.test(text)) return;
      problems.push(`console: ${text}`);
    });
    page.on('requestfailed', (req) => {
      problems.push(`request failed: ${req.url()} (${req.failure() ? req.failure().errorText : 'unknown'})`);
    });
    page.on('response', (res) => {
      if (res.status() < 400 || res.url().endsWith('/favicon.ico')) return;
      problems.push(`response: HTTP ${res.status()} ${res.url()}`);
    });
    await page.goto(url, { waitUntil: 'load', timeout: 60000 });
    try {
      await page.waitForFunction(
        () => {
          const canvas = document.getElementById('canvas');
          return !document.getElementById('status') && !!canvas && canvas.width > 0;
        },
        null,
        { timeout: 120000 },
      );
    } catch (err) {
      const notice = await page.evaluate(() => {
        const el = document.getElementById('status-notice');
        return el ? (el.textContent || '').trim() : '';
      });
      problems.push(`boot: engine did not reach its main loop${notice ? `; status notice: ${notice}` : ''}`);
    }
    await page.waitForTimeout(1000);
    verdict = problems.slice();
    page.removeAllListeners('pageerror');
    page.removeAllListeners('console');
    page.removeAllListeners('requestfailed');
    page.removeAllListeners('response');
  } finally {
    await browser.close().catch(() => {});
    server.closeAllConnections();
    server.close();
  }
  if (verdict.length > 0) {
    verdict.forEach((line) => console.error(line));
    process.exit(1);
  }
  console.log('web smoke ok: the engine reached its main loop with no page, console or request error');
  process.exit(0);
}

main().catch((err) => {
  console.error(err.stack || String(err));
  process.exit(1);
});

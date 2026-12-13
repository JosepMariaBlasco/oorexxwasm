// longdir.js: does Node itself list a directory whose name is longer than
// 260 characters (fs.readdirSync, fs.opendirSync), with and without the
// \\?\ prefix?  For longpaths.rex's finding under Node on Windows.
//   node longdir.js [directory]
'use strict';
const fs = require('fs');
const path = require('path');
const base = path.join(process.argv[2] || require('os').tmpdir(), 'orx-longdir-' + process.pid);
const part = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
let dir = base;
const dirs = [];
for (let n = 1; n <= 8; n++) { dir = path.join(dir, part); dirs.push(dir); }
fs.mkdirSync(dir, { recursive: true });
console.log('node', process.version, 'libuv', process.versions.uv);
for (const d of dirs) {
  const out = [];
  for (const name of [d, '\\\\?\\' + d]) {
    let r;
    try { r = 'readdir ' + fs.readdirSync(name).length; } catch (e) { r = 'readdir ' + e.code; }
    try { const h = fs.opendirSync(name); let k = 0; while (h.readSync()) k++; h.closeSync(); r += ' opendir ' + k; } catch (e) { r += ' opendir ' + e.code; }
    try { const fd = fs.openSync(name, 'r'); r += ' open ok'; fs.closeSync(fd); } catch (e) { r += ' open ' + e.code; }
    out.push(r);
  }
  console.log('length', d.length, '|', out[0], '| \\\\?\\:', out[1]);
}
fs.rmSync(base, { recursive: true, force: true });

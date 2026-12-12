// exlock.js: does libuv honour UV_FS_O_EXLOCK (0x10000000, "exclusive
// sharing mode", uv/win.h) when Node is given it in a numeric flags
// argument?  Node does not list it in fs.constants.  Two opens of one file,
// the first held while the second is tried; one line per pair.
//   node exlock.js [directory]
'use strict';
const fs = require('fs');
const path = require('path');
const c = fs.constants;
const EXLOCK = 0x10000000;
const dir = process.argv[2] || process.cwd();
const file = path.join(dir, 'exlock-probe.tmp');
fs.writeFileSync(file, 'x');

const opens = {
  'read': c.O_RDONLY,
  'write': c.O_WRONLY,
  'rdwr': c.O_RDWR,
  'read+exlock': c.O_RDONLY | EXLOCK,
  'rdwr+exlock': c.O_RDWR | EXLOCK,
};
console.log('platform =', process.platform, 'node', process.version, 'libuv', process.versions.uv);
for (const [n1, f1] of Object.entries(opens)) {
  for (const [n2, f2] of Object.entries(opens)) {
    let fd1, fd2, out;
    try { fd1 = fs.openSync(file, f1); } catch (e) { console.log(`${n1} / ${n2}: first !! ${e.code}`); continue; }
    try { fd2 = fs.openSync(file, f2); out = 'opened'; } catch (e) { out = 'refused ' + e.code; }
    console.log(`${n1} / ${n2}: ${out}`);
    if (fd2 !== undefined) fs.closeSync(fd2);
    fs.closeSync(fd1);
  }
}
// a write through an exclusive descriptor still works
const fd = fs.openSync(file, c.O_RDWR | EXLOCK);
fs.writeSync(fd, 'written');
fs.closeSync(fd);
console.log('write through exlock =', fs.readFileSync(file, 'utf8'));
fs.unlinkSync(file);

// What Node.js says of links on Windows; run by links-node.rex in its directory.
const fs = require('fs');
const t = (f) => { try { const r = f(); return r === undefined ? 'ok' : r; } catch (e) { return e.code; } };
for (const n of ['A', 'link', 'broken', 'dir', 'dirlink', 'dirbroken', 'junction', 'deadj']) {
  const s = t(() => { const x = fs.statSync(n); return x.isDirectory() ? 'dir' : 'file'; });
  const l = t(() => { const x = fs.lstatSync(n); return `link=${x.isSymbolicLink()} dir=${x.isDirectory()} mode=${x.mode.toString(8)} size=${x.size} nlink=${x.nlink}`; });
  console.log(n.padEnd(10), 'access F', t(() => fs.accessSync(n)), 'W', t(() => fs.accessSync(n, fs.constants.W_OK)),
    '| stat', s, '| lstat', l, '| readlink', t(() => fs.readlinkSync(n)), '| realpath', t(() => fs.realpathSync.native(n) && 'ok'));
}
for (const n of ['dirlink', 'dirbroken', 'junction', 'deadj']) console.log('rmdir', n, t(() => fs.rmdirSync(n)), 'still there', t(() => fs.lstatSync(n) && 'yes'));

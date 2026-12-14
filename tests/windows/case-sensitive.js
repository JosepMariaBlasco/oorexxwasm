// What Node sees of a directory, for tests/windows/case-sensitive.rex:
// node case-sensitive.js <directory>
const fs = require('fs'), path = require('path'), cp = require('child_process');
const dir = process.argv[2];
console.log('   node: argument', JSON.stringify(dir), 'resolved', JSON.stringify(path.win32.resolve(dir)));
try {
  const names = fs.readdirSync(dir);
  console.log('   node: readdir', JSON.stringify(names));
  for (const n of names) {
    const other = n.replace(/[A-Za-z]/g, c => c === c.toLowerCase() ? c.toUpperCase() : c.toLowerCase());
    try { fs.lstatSync(path.join(dir, other)); console.log('   node: lstat', other, 'found'); }
    catch (e) { console.log('   node: lstat', other, e.code); }
  }
} catch (e) { console.log('   node: readdir', e.code); }
try {
  const out = cp.execFileSync('fsutil.exe', ['file', 'queryCaseSensitiveInfo', path.win32.resolve(dir)], {encoding: 'utf8'});
  console.log('   node: fsutil', JSON.stringify(out.trim()));
} catch (e) { console.log('   node: fsutil failed', e.status, JSON.stringify(String(e.stdout || '').trim())); }

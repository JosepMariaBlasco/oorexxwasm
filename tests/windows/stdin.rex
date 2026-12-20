/* LINES(), CHARS() and LINEIN() when standard input is NUL, a file, a pipe  */
/* or nothing, one fact per line.  Run it with native ooRexx on Windows      */
/* (windows-native.yml, "program") and under Node (suite.yml), and compare.  */
if .File~separator \== "\" then do; say "only for Windows, or a host on Windows"; exit 1; end
me = '"'.RexxInfo~executable'"'
call lineout "stdin-probe.rex", 'say lines() chars() lines() "["linein()"]" lines() chars()'
call lineout "stdin-probe.rex"
call lineout "stdin-probe.txt", "one"; call lineout "stdin-probe.txt", "two"; call lineout "stdin-probe.txt"
call try "NUL", me "stdin-probe.rex < NUL"
call try "file", me "stdin-probe.rex < stdin-probe.txt"
call try "pipe", "type stdin-probe.txt |" me "stdin-probe.rex"
call lineout "stdin-loop.rex", 'n = 0; do while lines() > 0; call linein; n = n + 1; end; say n "lines"'
call lineout "stdin-loop.rex"
call lineout "stdin-wait.rex", 'call SysSleep 2; say "late"; say "later"'; call lineout "stdin-wait.rex"
call lineout "stdin-none.rex", 'exit'; call lineout "stdin-none.rex"
call try "loop", "type stdin-probe.txt |" me "stdin-loop.rex"
call try "late", me "stdin-wait.rex |" me "stdin-loop.rex"
call try "empty", me "stdin-none.rex |" me "stdin-probe.rex"
/* what Node sees, where there is one */
call lineout "stdin-probe.js", 'const fs = require("fs"); const s = fs.fstatSync(0); let r;'
call lineout "stdin-probe.js", 'try { const b = Buffer.alloc(99); r = fs.readSync(0, b, 0, 99, null); } catch (e) { r = e.code; }'
call lineout "stdin-probe.js", 'console.log(process.version, "mode", s.mode.toString(8), "fifo", s.isFIFO(), "char", s.isCharacterDevice(), "file", s.isFile(), "tty", require("tty").isatty(0), "read", r);'
call lineout "stdin-probe.js"
call try "js nul", "node stdin-probe.js < NUL"
call try "js pip", "type stdin-probe.txt | node stdin-probe.js"
exit 0
try: procedure
  parse arg name, command
  address system command with output stem out. error stem err.
  say left(name, 6) "rc" rc "out" out.0 out.1 "err" err.0
  return

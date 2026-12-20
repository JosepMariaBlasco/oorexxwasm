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
exit 0
try: procedure
  parse arg name, command
  address system command with output stem out. error stem err.
  say left(name, 6) "rc" rc "out" out.0 out.1 "err" err.0
  return

/* A Windows host's case sensitivity and same file (suite.yml's program):
   File~isCaseSensitive in directories with and without fsutil's flag
   (empty, with names whose case differs, with one name only), SysFileTree
   in them, and whether two names are the same file for SysFileCopy and
   SysFileMove (the same name in another case, a hard link, two files
   whose names differ only in case).  One line each: ok or FAIL, what was
   expected, what came. */
signal on syntax
failures = 0
base = .File~new("orx-case-" || random(1, 99999), .File~temporaryPath)~absolutePath
call SysMkDir base
here = directory()
say "-- temporaryPath" .File~temporaryPath", base" base", exists" SysIsFileDirectory(base)

-- a directory as Windows makes it: not case-sensitive
call check .File~new(base)~isCaseSensitive, 0, "empty directory (fsutil's message)"
call write base"\name.txt", "x"
call see base
say "-- name.txt exists" SysFileExists(base"\name.txt") .File~new(base"\name.txt")~exists
call check .File~new(base)~isCaseSensitive, 0, "directory with name.txt (NAME.TXT found)"
call check .File~new(base"\name.txt")~isCaseSensitive, 0, "name.txt"
call check .File~new(base"\none\deeper")~isCaseSensitive, 0, "a name that does not exist (its directory)"
call check SysFileCopy(base"\name.txt", base"\NAME.TXT") \= 0, 1, "SysFileCopy name.txt NAME.TXT refused (the same file)"
call check SysFileCopy(base"\name.txt", base"\copy.txt"), 0, "SysFileCopy name.txt copy.txt"
call directory base
call check SysFileCopy("name.txt", "copy2.txt"), 0, "SysFileCopy name.txt copy2.txt (in the directory)"
'copy /y name.txt copy3.txt > nul'
say "-- cmd copy rc" rc
call directory here
call see base
call check SysFileCopy(base"\name.txt", base"\copy.txt"), 0, "SysFileCopy over another file"
'mklink /H "'base'\hard.txt" "'base'\name.txt" > nul'
if rc = 0 then
  call check SysFileCopy(base"\name.txt", base"\hard.txt") \= 0, 1, "SysFileCopy onto its hard link refused (the same file)"
else
  say "-- mklink /H failed, rc" rc

-- a directory made case-sensitive
sens = base"\sens"
call SysMkDir sens
'fsutil file setCaseSensitiveInfo "'sens'" enable > nul'
if rc \= 0 then do
  say "-- fsutil setCaseSensitiveInfo failed, rc" rc "(nothing more to check)"
  signal done
end
call see sens
call value "ORX_CASE_DEBUG", 1, "ENVIRONMENT"
'rexx "'here'\case-sensitive-one.rex"' sens
call value "ORX_CASE_DEBUG", "", "ENVIRONMENT"
call check .File~new(sens)~isCaseSensitive, 1, "empty case-sensitive directory (fsutil's message)"
call write sens"\x.txt", "x"
call see sens
call check .File~new(sens)~isCaseSensitive, 1, "case-sensitive directory with x.txt (X.TXT not there)"
call check .File~new(sens"\x.txt")~isCaseSensitive, 1, "x.txt in it"
call write sens"\a.txt", "lower"
call write sens"\A.TXT", "upper"
call check .File~new(sens)~isCaseSensitive, 1, "case-sensitive directory with a.txt and A.TXT"
call check SysFileTree(sens"\*.TXT", "found.", "FO"), 0, "SysFileTree *.TXT"
call check found.0, 2, "SysFileTree *.TXT finds a.txt and A.TXT (a pattern matches without case, as FindFirstFile)"
call check SysFileCopy(sens"\a.txt", sens"\A.TXT"), 0, "SysFileCopy a.txt A.TXT (two files)"
call check charin(sens"\A.TXT", 1, 5), "lower", "A.TXT has a.txt's content"
call stream sens"\A.TXT", "c", "close"
call check SysFileMove(sens"\x.txt", sens"\X.TXT"), 0, "SysFileMove x.txt X.TXT (another name)"
call check SysFileExists(sens"\X.TXT") & \SysFileExists(sens"\x.txt"), 1, "X.TXT there, x.txt not"
'fsutil file setCaseSensitiveInfo "'sens'" disable > nul'

done:
'rmdir /s /q "'base'"'
say failures "failures"
exit failures > 0

see: procedure expose here
  use arg dir
  'node "'here'\case-sensitive.js" "'dir'"'
  return

check: procedure expose failures
  use arg got, expected, what
  if got == expected then say "ok  " what
  else do
    say "FAIL" what": expected" expected", got" got
    failures += 1
  end
  return

write: procedure
  use arg file, text
  call charout file, text
  call stream file, "c", "close"
  return

syntax:
  say "FAIL syntax error" condition("o")~code "line" sigl":" condition("o")~errortext
  exit 1

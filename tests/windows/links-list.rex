/* links-list.rex -- listing a directory by the name of a link, and trees with */
/* links that go round, on Windows: native ooRexx and Node.                    */
home = directory(); d = "links-list-scratch"; call SysMkDir d; call directory d; here = directory()
call SysMkDir "dir"; call SysMkDir "dir\sub"; call put "dir\inside"; call put "dir\sub\deep"
address system "mklink /d dirlink dir >nul"; address system "mklink /j junction dir >nul"
do n over "dir", "dirlink", "junction", "dirlink\", "junction\sub"
  say left(n, 13) "list" .File~new(n)~list~items "listFiles" .File~new(n)~listFiles~items "in it" tree(n"\*", "BO") "below" tree(n"\*", "BSO") "itself" tree(n, "BO")
end
say "all" tree("*", "BSO") "files" tree("*", "FSO") "directories" tree("*", "DSO")
call SysMkDir "round"; call put "round\f"
address system "mklink /j round\j round >nul"
call time "R"; say "junction that goes round: files" tree("round\*", "FSO") "longest" longest "in time" (time("E") < 60)
call SysRmDir "round\j"; address system "mklink /d round\j ..\round >nul"
call time "R"; say "link that goes round: files" tree("round\*", "FSO") "longest" longest "in time" (time("E") < 60)
call SysRmDir "round\j"
call directory home
exit
tree: procedure expose longest
  call SysFileTree arg(1), "t.", arg(2); longest = 0
  do i = 1 to t.0; longest = max(longest, t.i~countStr("\j\")); end
  return t.0
put: call charout arg(1), "x"; call stream arg(1), "c", "close"; return

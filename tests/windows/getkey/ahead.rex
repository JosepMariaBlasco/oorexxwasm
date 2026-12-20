/* ahead.rex -- run by modified.py: what was typed while the program slept */
parse arg what
call charout , "SLEEPING"; call SysSleep 1.5; say
a = SysGetKey("NOECHO")
if what == "line" then do; say "key" c2x(a); say "LINE"; say "line ["linein()"]"; end
else do 4 while a \== ""           /* up to the Esc, which is the last */
  call charout , c2x(a)" "
  if a == "1B"x | a == "b" then leave
  a = SysGetKey("NOECHO")
end
say "DONE"

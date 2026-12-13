/* longpaths.rex: SysFileTree's test_long_paths_windowsonly step by step,  */
/* to compare native Windows with a hosted build on Windows (Node, JAVA):  */
/* 75 nested directories through the \\?\ prefix (about 4,000 characters), */
/* SysMkDir's codes, what exists, and what SysFileTree "so" lists.         */
parse source . . me
root = "\\?\" || .File~new(.File~temporaryPath)~absolutePath || "\orx-long-" || random(1, 99999) || "\"
call SysMkDir left(root, length(root) - 1)
dir = .String~alpha || "\"
dirs = .Array~new
codes. = 0; codeList = ""
do n = 1 to 75
  dirPath = root || dir~copies(n)
  dirs~append(dirPath)
  rc = SysMkDir(dirPath)
  if codes.rc = 0 then codeList = codeList rc
  codes.rc += 1
  if n <= 3 | n = 10 | n = 75 | (rc \= 0 & rc \= 183) then
    say "SysMkDir" n "length" length(dirPath) "rc" rc
end
do c over codeList~makeArray(" ")
  say "SysMkDir rc" c":" codes.c "times"
end
say "exists 1:" SysIsFileDirectory(dirs[1]) " 10:" SysIsFileDirectory(dirs[10]) " 75:" SysIsFileDirectory(dirs[75])
say ".File 75:" .File~new(dirs[75])~isDirectory

rc = SysFileTree(root || dir, "f.", "so")
say "SysFileTree rc" rc "lines" f.0
do i = 1 to min(f.0, 4)
  say "  " i length(f.i) left(f.i, 60) "..." right(f.i, 30)
end
if f.0 > 4 then say "   ..." f.0 length(f.[f.0]) right(f.[f.0], 30)
-- each directory listed alone, around 260 characters
do n = 2 to 6
  rc = SysFileTree(dirs[n] || "*", "h.", "B")
  l = .File~new(dirs[n])~list
  say "level" n "length" length(dirs[n]) "SysFileTree rc" rc "lines" h.0 " .File~list" (l~isNil)~?(".nil", l~items)
  rc = SysFileTree(substr(dirs[n], 5) || "*", "h.", "B")
  say "        without \\?\ SysFileTree rc" rc "lines" h.0
end
-- without the prefix
plain = substr(root, 5)
rc = SysFileTree(plain || dir, "g.", "so")
say "without \\?\: SysFileTree rc" rc "lines" g.0
do i = 1 to min(g.0, 2)
  say "  " i length(g.i) left(g.i, 60)
end

do i = dirs~items to 1 by -1
  call SysRmDir dirs[i]
end
call SysRmDir left(root, length(root) - 1)

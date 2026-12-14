/* Names that mix / and \ on a Unix host (Linux, macOS), natively or under
   Node: the same lines are expected from both (compare their output).
   On Unix "\" is not a separator but a character of a name: d\a.txt is a
   file of that name in the current directory, not a.txt in d.
   Run in an empty directory: rexx mixed-separators.rex */
here = directory()
call SysMkDir "d"
call write "d/a.txt", "in d"
call write "d\a.txt", "backslash in the name"
call SysMkDir "e\f"

names = .array~of("d/a.txt", "d\a.txt", "./d/../d/a.txt", "d//a.txt", "d/./a.txt", -
                  "d\..\d\a.txt", "e\f", "e\f/", "e/f", "nothere\x/y")
do name over names
  say "--" name
  say "   qualify     " show(qualify(name))
  say "   query exists" show(stream(name, "c", "query exists"))
  say "   SysFileExists" SysFileExists(name) " SysIsFileDirectory" SysIsFileDirectory(name)
  f = .File~new(name)
  say "   .File        exists" f~exists "isFile" f~isFile "isDirectory" f~isDirectory
  say "   .File name   " show(f~name) "| parent" show(f~parent) "| absolutePath" show(f~absolutePath)
  say "   filespec     d" show(filespec("d", name)) "p" show(filespec("p", name)) "n" show(filespec("n", name))
  call SysFileTree name, "t.", "FO"
  say "   SysFileTree F" t.0 (t.0 > 0)~?(show(t.1), "")
  call SysFileTree name, "t.", "DO"
  say "   SysFileTree D" t.0 (t.0 > 0)~?(show(t.1), "")
  if f~exists & f~isFile then say "   charin       " charin(name, 1, 30)
  call stream name, "c", "close"
end

say "-- listing of the directory"
call SysFileTree "*", "t.", "BO"
do i = 1 to t.0; list.i = show(t.i); end
list.0 = t.0
call SysStemSort "list."
do i = 1 to list.0; say "  " list.i; end

say "-- directory"
say "   directory('e\f')" show(directory("e\f")); call directory here
say "   directory('d/')  " show(directory("d/")); call directory here

say "-- deleting"
say "   SysFileDelete d\a.txt" SysFileDelete("d\a.txt") " then exists" SysFileExists("d\a.txt") SysFileExists("d/a.txt")
say "   .File e\f delete" .File~new("e\f")~delete " then exists" SysFileExists("e\f")
say "   SysFileDelete d/a.txt" SysFileDelete("d/a.txt") " then exists" SysFileExists("d/a.txt")
call SysRmDir "d"
exit

show: procedure expose here
  use arg s
  return s~changeStr(here, "$CWD")

write: procedure
  use arg file, text
  call charout file, text
  call stream file, "c", "close"
  return

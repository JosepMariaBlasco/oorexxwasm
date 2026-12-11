/* wildcards.rex -- what SysFileTree's patterns match, one pattern per line.
 *
 * A measurement, not a check: run it with native ooRexx on Windows and with
 * a hosted build on a Windows host, and compare the outputs line by line.
 * Safe anywhere: it works in a directory of its own under the temporary one
 * (printed as <scratch>), which it removes at the end.  Lines that begin
 * "#" say who runs and are expected to differ.
 *
 * Each line: the pattern, SysFileTree's return code, and the names it found
 * ('BO', relative to <scratch>, sorted, caseless), as [name] [name]...
 */
parse source . . me
say "#" me
parse version v; say "# version" v
say "# platform" .RexxInfo~platform

sep = .File~separator
base = .File~temporaryPath
if right(base, 1) \== sep then base = base || sep
scratch = SysTempFileName(base"orx-wild-?????")
if SysMkDir(scratch) \= 0 then do
  say "cannot make" scratch
  exit 1
end
start = directory()
call directory scratch
here = directory()
say "# scratch" here

files = .array~of( -
  "noext", "a.txt", "ab.txt", "abc.txt", "Ab.TXT2", "x.txt1", "x.tx", -
  "a.b.c", "a.b", ".dot", "dot.", "a[1].txt", "a1.txt", "longname.extension", -
  "x y.txt", "~tilde", "a;b", "a,b")
made = .array~new
do f over files
  -- "dot." cannot be made on Windows (the trailing period goes): whatever
  -- the system makes of it is what is there
  s = .Stream~new(f)
  if s~open("write replace") == "READY:" then do
    call charout f, "x"
    s~close
    made~append(f)
  end
end
call SysMkDir "dir"
call SysMkDir "dir.d"
say "# made" made~makeString("L", " ") "dir dir.d"

patterns = .array~of( -
  "*", "*.*", "*.", ".*", "*.*.*", "**", -
  "*.txt", "*.TXT", "*.tx", "*.tx?", "*.t?t", "*.t??", "*.?", "*.??", "*.????", -
  "?.txt", "??.txt", "???.txt", "????.txt", "a?.txt", "a??.txt", -
  "noext.*", "noext?", "noext??", "noex?", "noex??", "noext.", "noext.?", -
  "a.*", "a.b.*", "a.*.c", "x.txt*", "*1", "*t", "*.txt?", "x.txt?", -
  "a[1].txt", "a[12].txt", "a?1?.txt", "a[*", -
  "dir", "dir.*", "dir*", "dir.", "d*.", "*.d", -
  "dot", "dot.", "dot.*", ".dot", ".d*", "*dot", -
  "longname.*", "longna~1.*", "LONGNA~1.EXT", "*~*", -
  "x y.txt", "x?y.txt", "a;b", "a,b", "~tilde", "~*")

do p over patterns
  rc = SysFileTree(p, "found.", "BO")
  names = .array~new
  do i = 1 to found.0
    n = found.i
    if abbrev(n~upper, (here || sep)~upper) then n = substr(n, length(here) + 2)
    names~append(n)
  end
  names = names~sortWith(.CaselessComparator~new)
  line = left("["p"]", 22) "rc" rc "("names~items":"
  do n over names
    line ||= " ["n"]"
  end
  say line")"
end

call directory start
-- remove what was made
call SysFileTree here || sep || "*", "all.", "FO"
do i = 1 to all.0
  call SysFileDelete all.i
end
call SysRmDir here || sep || "dir"
call SysRmDir here || sep || "dir.d"
say "# scratch removed" SysRmDir(here)

/* filespec.rex -- FILESPEC's parts of names with a colon (and without), on
 * Windows.  Safe anywhere: it touches no file.
 *
 * One line per name: the name, then each part D, P, N, L and E in brackets,
 * so that native ooRexx and the hosted builds can be compared line by line.
 * The names with a colon after a delimiter come last: if one ends the
 * program, the lines before it still say what they say.
 */
parse source . . me
say "#" me
parse version v; say "# version" v
say "# platform" .RexxInfo~platform

names = .array~of( -
  "C:\dir\file.ext", "C:file.ext", "C:", "c:\", "x:", "1:\x", "::", ":x", -
  "\\?\C:\x", "\\?\C:\dir\file.ext", "\\?\C:", "\\?\UNC\server\share\x", -
  "\\.\NUL", "\\.\C:\x", "\\server\share\dir\file.ext", "\\server\share", -
  "NUL:", "NUL", "CON:", "COM1:", "nul:\x", "LPT1:x.y", -
  "dir\file.ext", "dir/file.ext", "/dir/file.ext", "file.ext", "file", ".x", -
  "a:b:c", "C:\a:b", "ab:\x\y.z", -
  "a\b:c", "a/b:c", "\x\y:z.e" -
)

signal on syntax
do n over names
  say "["n"]" -
      "D["filespec("D", n)"]" "P["filespec("P", n)"]" "N["filespec("N", n)"]" -
      "L["filespec("L", n)"]" "E["filespec("E", n)"]"
end
say "# end"
exit 0

syntax:
  say "SYNTAX" condition("o")~code condition("o")~message
  exit 1

/* File names with a mix of '/' and '\' on Windows: native ooRexx and a
   host such as Node should answer the same, line for line. */
parse source os .
say 'mixed-slashes:' os
tmp = value('TEMP',, 'ENVIRONMENT')
call SysMkDir tmp'\mixslash'
f1 = tmp'/mixslash/a.txt'
f2 = tmp'\mixslash/b.txt'
call lineout f1, 'one'; call lineout f1
call lineout f2, 'two'; call lineout f2
names = .array~of(f1, f2, tmp'/mixslash\a.txt', tmp'\mixslash\b.txt', 'C:/Windows/System32\drivers/etc\hosts')
do n over names
  say '  qualify' qualify(n)~substr(qualify(n)~lastPos('mixslash') + 0)~left(20) -
      'exists' SysFileExists(n) 'stream' stream(n, 'c', 'query exists')~length > 0 -
      'linein' linein(n)~left(5) || stream(n, 'c', 'close')~left(0)
end
say '  qualify hosts:' qualify('C:/Windows/System32\drivers/etc\hosts')
say '  .File:' .File~new(tmp'/mixslash\a.txt')~exists .File~new(tmp'/mixslash\a.txt')~name
say '  directory:' directory(tmp'/mixslash') == qualify(tmp'\mixslash')
call SysFileTree tmp'/mixslash/*.txt', 'ft.', 'FO'
say '  SysFileTree' ft.0
do i = 1 to ft.0; say '   ' ft.i~substr(ft.i~pos('mixslash')); end
say '  filespec:' filespec('P', 'C:/a\b/c.txt') filespec('N', 'C:/a\b/c.txt')
call SysFileDelete tmp'/mixslash/a.txt'; call SysFileDelete tmp'\mixslash\b.txt'
call directory tmp; call SysRmDir tmp'/mixslash'

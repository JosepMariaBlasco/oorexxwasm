/* links-node.rex -- links, broken and not, as Node.js itself sees them on     */
/* Windows (links-node.js), to explain links.rex.                              */
home = directory(); d = "links-node-scratch"; call SysMkDir d; call directory d
call charout "A", "hello"; call stream "A", "c", "close"
call SysMkDir "dir"; call SysMkDir "gone"
address system "mklink link A >nul"; address system "mklink broken none >nul"
address system "mklink /d dirlink dir >nul"; address system "mklink /d dirbroken nodir >nul"
address system "mklink /j junction dir >nul"; address system "mklink /j deadj gone >nul"
call SysRmDir "gone"
address system "node ..\links-node.js"
call directory home

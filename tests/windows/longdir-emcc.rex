/* longdir-emcc.rex: runs longdir-emcc.js (longdir.c built with emcc        */
/* -sNODERAWFS, next to this program) with the Node on PATH, in a fresh     */
/* directory under the temporary one: opendir()/readdir() of directories    */
/* longer than 260 characters through Emscripten.  For suite.yml's program. */
parse source . . me
base = .File~new(.File~temporaryPath)~absolutePath || "\orx-emcc-" || random(1, 99999)
call SysMkDir base
'node "'filespec("location", me)'longdir-emcc.js" "'base'"'
say "longdir-emcc.js RC =" rc
'rmdir /s /q "'base'"'

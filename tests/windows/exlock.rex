/* exlock.rex: runs exlock.js (next to this program) with the Node that is   */
/* on PATH, in the current directory: whether libuv honours                  */
/* UV_FS_O_EXLOCK from a numeric flags argument.  For suite.yml's program.   */
parse source . . me
here = filespec("location", me)
'node "'here'exlock.js" "'directory()'"'
say "exlock.js RC =" rc

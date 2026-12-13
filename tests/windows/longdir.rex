/* longdir.rex: runs longdir.js (next to this program) with the Node that  */
/* is on PATH: whether Node lists directories longer than 260 characters.  */
/* For suite.yml's program.                                                */
parse source . . me
'node "'filespec("location", me)'longdir.js"'
say "longdir.js RC =" rc

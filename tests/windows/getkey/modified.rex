/* modified.rex -- run by modified.py: the bytes that SysGetKey gives up to a "z", until a "q" */
say "READY"
do n = 1
  got = ""
  do forever
    k = SysGetKey("NOECHO")
    if k == "q" then exit
    if k == "z" then leave
    got = got c2x(k)
  end
  say "["strip(got)"]<"n">"
end

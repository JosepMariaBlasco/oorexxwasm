/* modified.rex -- run by modified.py: the bytes that SysGetKey gives up to a "z", until a "~" */
say "READY"
do n = 1
  got = ""
  do forever
    k = SysGetKey("NOECHO")
    if k == "~" then exit
    if k == "z" then leave
    got = got c2x(k)
  end
  say "["strip(got)"]<"n">"
end

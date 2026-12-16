/* From the bugs Claude (#2248): how often each way of testing shows the bug. */
-- in how many of 30 seconds does each loop show the bug?
sem = .EventSemaphore~new; old = 0; new = 0; secs = 30
do secs
  wait = 980000 - time("L")~right(6); if wait < 0 then wait += 1000000
  call SysSleep wait / 1000000
  hit = 0
  do while time("L")~right(6) >= 980000
    if sem~wait(0.02) then hit = 1
  end
  old += hit
end
do secs
  wait = 980000 - time("L")~right(6); if wait < 0 then wait += 1000000
  call SysSleep wait / 1000000
  ms = time("L")~substr(10, 3)
  do until ms \== last, ms // 4 == 0
    last = ms
    ms = time("L")~substr(10, 3)
  end
  new += sem~wait((1000 - ms) / 1000)
end
say "the loop of wait(0.02):" old "of" secs "seconds; the computed wait:" new "of" secs

/* semaphore-offset.rex -- #2248 under Node: time("L") and the semaphores' own  */
/* clock (Date.now()) differ, by an amount of each process.  In each of six     */
/* processes, in how many of 3 seconds the bug shows when the wait is computed  */
/* for a difference of k milliseconds, and with ten threads 1 ms apart.         */
parse arg child
if child == "" then do
  parse source . . me
  do 6; address system 'rexx "'me'" child'; end
  exit
end
sem = .EventSemaphore~new; line = ""
do k = -2 to 4
  hit = 0
  do 3
    call until 960000
    ms = time("L")~substr(10, 3)
    do until ms \== last, (ms - k) // 4 == 0
      last = ms; ms = time("L")~substr(10, 3)
    end
    hit += sem~wait((1000 - ms + k) / 1000)
    call SysSleep 0.02
  end
  line = line "k="k":"hit
end
hit = 0
do 3
  call until 975000
  w = .array~new
  do 10; w~append(.Waiter~new~~go(sem, 0.02)); call SysSleep 0.001; end
  call SysSleep 0.1; one = 0
  do x over w; one = max(one, x~posted); end
  hit += one
end
say line "ten threads:"hit
exit
until: use arg us; d = us - time("L")~right(6); if d < 0 then d += 1000000; call SysSleep d/1000000; return
::class Waiter
::attribute posted unguarded
::method go unguarded; expose posted; use arg s, t; posted = 0; reply; posted = s~wait(t)

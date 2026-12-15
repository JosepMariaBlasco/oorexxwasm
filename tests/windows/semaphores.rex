/* semaphores.rex -- the classes EventSemaphore and MutexSemaphore, one fact
 * per line, to compare native ooRexx with the hosted builds.  Safe: it only
 * uses threads of its own process.
 */
parse version v; say "# version" v
say "# platform" .RexxInfo~platform
say "## event"
e = .EventSemaphore~new
say "new is posted" e~isPosted
e~post; e~post
say "stays posted" e~wait(0) e~wait(0.01) e~wait e~isPosted
e~reset
say "one reset is enough" e~isPosted
do t over 0.05, 0.3, 1.2, .TimeSpan~fromSeconds(0.2)
  call time "R"; r = e~wait(t); d = time("E")
  s = t; if t~isA(.TimeSpan) then s = t~totalSeconds
  say "wait" s "->" r "took its time" (d >= s - 0.003 & d < s + 0.25)
end
do t over 0, 0.0004
  call time "R"; r = e~wait(t); say "wait" t "->" r "at once" (time("E") < 0.05)
end
do t over "x", "", .nil, "1E400"
  say "argument" t~string~left(8) tried(e, t)
end
w = .array~new
do 10; w~append(.Worker~new~~go(e)); end
call SysSleep 0.2
say "woken before post" count(w)
e~post; call SysSleep 0.3
say "woken by one post" count(w)
e~reset
w = .array~new
do 10; w~append(.Worker~new~~go(e)); end
call SysSleep 0.3
e~~post~reset; call SysSleep 0.3
n = count(w); say "post and reset at once wakes: all or none" (n = 0 | n = 10)
e~post; call SysSleep 0.2; say "then post" count(w)
early = 0; late = 0
e = .EventSemaphore~new
do 3000
  if e~wait(0.001) then early += 1
end
say "3000 waits of 1 ms, nobody posts: answered posted" early

say "## mutex"
m = .MutexSemaphore~new
say "release not held" m~release
say "acquire 3" m~acquire m~acquire(0) m~acquire(0.01)
o = .Owner~new(m)
say "another thread: acquire(0)" o~try(0) "acquire(.2)" o~try(0.2) "release" o~free
say "release 4" m~release m~release m~release m~release
h = .Holder~new(m)
h~hold(0.4); call SysSleep 0.1
say "held: acquire(0)" m~acquire(0)
call time "R"; r = m~acquire(0.1); d = time("E"); say "held: acquire(.1)" r "took its time" (d > 0.095 & d < 0.35)
call time "R"; r = m~acquire; d = time("E"); say "acquire after the holder's thread ends" r "waited" (d > 0.05 & d < 0.6)
say "release" m~release
h~hold(0.3); call SysSleep 0.1
call time "R"; r = m~acquire(5); d = time("E"); say "acquire(5) gets it early" r (d < 0.6)
m~release
c = .Counter~new(m); do 8; c~run; end
call SysSleep 0.1; c~finish
say "8 threads, 200 increments each" c~n
bad = 0
h~hold(1.5); call SysSleep 0.1
short = 0
call time "R"
do 1000 while time("E") < 1.2
  t0 = time("E"); if m~acquire(0.001) then bad += 1
end
say "acquire(.001) of a held one" bad
m~acquire; m~release
say "done"
exit

tried: procedure
  use arg e, t
  signal on syntax name argbad
  return "->" .Trier~new~go(e, t)
argbad: return "error" condition("O")~code

count: procedure
  use arg w
  n = 0; do x over w; n += x~done; end
  return n

::class Trier
::method go unguarded
  use arg e, t
  if t = "1E400" then return "(not tried: it waits for ever)"
  return e~wait(t)
::class Worker
::attribute done unguarded
::method init; expose done; done = 0
::method go unguarded
  expose done
  use arg e
  reply
  r = e~wait
  done = 1
::class Owner
::method init; expose m; use arg m
::method try unguarded
  expose m; use arg t; return self~start("do", "A", t)~result
::method free unguarded
  return self~start("do", "R")~result
::method do unguarded
  expose m; use arg what, t
  if what = "A" then return m~acquire(t)
  return m~release
::class Holder
::method init; expose m; use arg m
::method hold unguarded
  expose m; use arg t
  reply
  m~acquire; call SysSleep t   /* never released: the thread ends */
::class Counter
::attribute n unguarded
::method init; expose m n left; use arg m; n = 0; left = 0
::method up; expose left; left += 1
::method down; expose left; left -= 1
::method finish; expose left; guard off when left = 0
::method run unguarded
  expose m n
  self~up
  reply
  do 200; m~acquire; x = n; if random(1, 10) = 1 then call SysSleep 0; n = x + 1; m~release; end
  self~down

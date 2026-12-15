/* semaphore-timeouts.rex -- waits with a timeout on a semaphore that nobody
 * posts, and on a mutex that another thread holds: none may end early.  A
 * deadline on a whole second is the case looked for.  Safe: it only uses
 * threads of its own process.  About a minute and a half.
 */
parse version v; say "# version" v
say "# platform" .RexxInfo~platform
e = .EventSemaphore~new; hit = 0
do 40
  u = time("L")~right(6); w = (500000 - u) // 1000000
  if w < 0 then w += 1000000
  call SysSleep max(0, w/1000000 - 0.0005)
  if e~wait(0.5) then hit += 1
end
say "40 waits of 0.5 s from .500: answered posted" hit
m = .MutexSemaphore~new; h = .Holder~new; h~hold(m); call SysSleep 0.1
do ms over 4, 20
  hit = 0; do 1000; if e~wait(ms/1000) then hit += 1; end
  say "1000 waits of" ms "ms: answered posted" hit
  hit = 0; got = 0
  do 1000
    call time "R"; if m~acquire(ms/1000) then got += 1
    if time("E") < ms/2000 then hit += 1
  end
  say "1000 acquires of" ms "ms: acquired" got "ended in under half the time" hit
end
h~stop

::class Holder
::method hold unguarded
  expose go; use arg m; go = 0
  reply
  m~acquire; guard on when go = 1
::method stop unguarded
  expose go; go = 1

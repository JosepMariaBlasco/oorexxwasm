/* js-extend-gc.rex: the pairs of .js~extend (a Rexx object and its           */
/* JavaScript object) are released by the two collectors, with no            */
/* .js~detach: a pair lives while Rexx holds the Rexx object or JavaScript    */
/* holds its object.  Node with --expose-gc (JavaScript's collector is run    */
/* by globalThis.gc(); Rexx's by making garbage).  Prints one line per        */
/* check; exits 1 if any fails.                                               */
.local~ok = 0; .local~bad = 0; .local~uninits = 0
js = .js
mk = js~Function~new("src", "return new Function(src)()")
js["Car"] = mk~call(.nil, "return class Car {" -
  "  constructor(name) { this.name = name; }" -
  "  describe() { return this.name + ' says ' + this.sound(); }" -
  "  sound() { return 'beep'; }" -
  "}")
.js~extend(.Pet, "Car")

-- 1. nobody holds them: the class's UNINIT runs, once each
do i = 1 to 200; p = .Pet~new("a" i); end
drop p
call collect
call check "dropped by both sides: all 200 released, UNINIT once each", .uninits == 200, .uninits

-- 2. JavaScript holds them alone: they live, and their overrides run
.local~uninits = 0
keep = js~newArray
do i = 1 to 100; keep~push(.Pet~new("k" i)); end
call collect
call check "held by JavaScript alone: none released", .uninits == 0, .uninits
says = mk~call(.nil, "return (a) => a.map((o) => o.describe()).join(',')")~call(.nil, keep)
call check "held by JavaScript alone: JavaScript calls their overrides", -
  says~countStr("woof") == 100, says~left(60)
call collect
call check "after those calls, still none released", .uninits == 0, .uninits
-- then JavaScript lets them go too
keep~length = 0
drop keep
call collect
call check "then dropped by JavaScript: all 100 released", .uninits == 100, .uninits

-- 3. Rexx holds one alone: it lives, and so does its JavaScript object
.local~uninits = 0
r = .Pet~new("rexx")
call collect
call check "held by Rexx alone: not released, its JavaScript object works", -
  .uninits == 0 & r~describe == "rexx says woof"

-- 4. JavaScript holds it, then Rexx takes it back and JavaScript lets go
js["box"] = .js~newArray(.Pet~new("back"))
call collect
b = js["box"][1]                    -- comes back to Rexx (held by JavaScript until now)
js["box"] = .js~undefined
call collect
call check "taken back by Rexx: it lives, overrides and all", -
  b~isA(.Pet) & b~describe == "back says woof" & .uninits == 0, .uninits
drop b r
call collect
call check "then dropped by Rexx too: both released", .uninits == 2, .uninits

-- 5. a subclass of an extending class: the UNINIT it inherits runs in its
-- own class's scope (it sees the variables INIT set there), and a method of
-- the subclass named RUN is not called in its place
.local~uninits = 0; .local~ranRun = 0
do i = 1 to 50; p = .Puppy~new("p" i); end
drop p
call collect
call check "a subclass: the inherited UNINIT sees its variables, all 50 released", -
  .uninits == 50 & .ranRun == 0, .uninits .ranRun

say
say .ok "passed," .bad "failed"
exit .bad > 0

check: procedure
  use arg name, ok, detail
  if ok then do; .local~ok += 1; say "ok   " name; end
  else do; .local~bad += 1; say "FAIL " name "("detail")"; end
  return

-- both collectors, a few rounds: Rexx's (garbage), a request (it takes what
-- Rexx found to JavaScript), JavaScript's, a request (what JavaScript found
-- comes back)
collect: procedure
  gc = .js~Function~new("globalThis.gc(); return 1")
  do 3
    do k = 1 to 20; a = .array~new; do j = 1 to 50000; a[j] = .mutableBuffer~new("xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"); end; drop a; end
    x = .js~Math~max(1, 2)
    do 3; x = gc~call(.nil); call SysSleep 0.05; end
    x = .js~Math~max(1, 2)
  end
  return

::requires "js.cls"

::class Pet subclass JSObject
::method init                       -- a variable for UNINIT (counted only if it sees it)
  expose tag
  tag = "mine"
  forward class (super)
::method sound                      -- Car's describe() calls it
  return "woof"
::method uninit                     -- the class's UNINIT: once, when the pair is over
  expose tag
  if tag == "mine" then .local~uninits += 1

::class Puppy subclass Pet
::method init
  expose age
  age = 1
  forward class (super)
::method run                        -- not to be confused with Object's RUN
  .local~ranRun += 1

/* js-extend.rex: tests of Rexx classes extending JavaScript classes          */
/* (.js~extend, wasm/web/js.cls), in the realm where Rexx runs: the worker's   */
/* in the browser, Node's under Node.  Prints one line per check; exits 1 if  */
/* any fails.                                                                 */
.local~ok = 0; .local~bad = 0
js = .js
mk = js~Function~new("src", "return new Function(src)()")   -- a value made by a JavaScript script

-- a JavaScript class, with a method that calls another (age), a getter and
-- setter (label), a constructor that calls an overridable method (kind)
car = mk~call(.nil, "return class Car {" -
  "  constructor(name, year) { this.name = name; this.year = year; this.made = this.kind(); }" -
  "  age() { return 2026 - this.year; }" -
  "  describe() { return this.name + ' is ' + this.age(); }" -
  "  kind() { return 'car'; }" -
  "  honk() { return 'beep'; }" -
  "  get label() { return '[' + this.name + ']'; }" -
  "  set label(v) { this.name = v; }" -
  "  static wheels() { return 4; }" -
  "}")
js["Car"] = car

ext = .js~extend(.MyCar, "Car")
call check "extend answers a JavaScript class", ext~js.typeOf == "function"
call check "its name is the Rexx class's", ext["name"] == "MYCAR"
call check "it extends the base", ext["prototype"]~js.instanceOf(car)

c = .MyCar~new("Seat", 2020)
call check "an instance is a JSObject and a MyCar", c~isA(.JSObject) & c~isA(.MyCar)
call check "the JavaScript object is a Car", c~js.instanceOf(car) & c~js.instanceOf(ext)
call check "Rexx calls its own method", c~age == 7
call check "JavaScript calls the override (describe -> this.age())", c~describe == "Seat is 7"
call check "~name:super reaches JavaScript's age()", c~baseAge == 6
call check "a method not overridden is JavaScript's", c~honk == "beep"
call check "INIT ran and passed the arguments on", c~inits == 1 & c["year"] == 2020
call check "the base constructor reached the override (self usable)", c["made"] == "rexx kind of Seat"
call check "getter overridden", c["label"] == "<Seat>"
call check "getter: ~label:super", c~superLabel == "[Seat]"
c["label"] = "Ibiza"
call check "setter overridden (Rexx saw it, then the base's)", c~lastSet == "Ibiza" & c["name"] == "IBIZA"

-- identity: the instance comes back from JavaScript as the Rexx object itself
a = js~newArray(c, "x")
back = a[1]
call check "identity: back from JavaScript as the same Rexx object", back == c & back~isA(.MyCar)
call check "identity: the same object, Rexx's ==", back~identityHash == c~identityHash

-- a condition in an override is a RexxError in JavaScript
probe = mk~call(.nil, "return (o) => { try { o.age(); return 'no error' } catch (e) { return e.name + ': ' + e.message } }")
c~failNext = 1
r = probe~call(.nil, c)
call check "a condition is a RexxError in JavaScript", r~left(10) == "RexxError:" & r~pos("Error 41") > 0
call check "and it does not stay", c~describe == "IBIZA is 7"

-- a JavaScript caller with its own array of them: sort with a method of the instances
cars = js~newArray(.MyCar~new("B", 2001), .MyCar~new("A", 2010), .MyCar~new("C", 1990))
sorter = mk~call(.nil, "return (l) => l.sort((x, y) => x.age() - y.age()).map((x) => x.name).join(',')")
call check "JavaScript sorts by the Rexx override", sorter~call(.nil, cars) == "A,B,C"

-- exact names the base does not have
.js~extend(.Greeter, js~Object, "greetMe")
g = .Greeter~new
call check "an exact name added: JavaScript calls it", mk~call(.nil, "return (o) => o.greetMe('Ana')")~call(.nil, g) == "hola Ana"
call check "without the exact name it is not there", mk~call(.nil, "return (o) => typeof o.other")~call(.nil, g) == "undefined"

-- a Rexx subclass of the extending class
s = .SportsCar~new("Cupra", 2024)
call check "a Rexx subclass: JavaScript reaches the inherited override", s~describe == "Cupra is 3"
call check "a Rexx subclass: ~kind:super is MyCar's", s~kind == "fast rexx kind of Cupra"

-- made by JavaScript (no Rexx object): the base's behaviour
plain = ext~new("Plain", 2000)
call check "made by JavaScript: no Rexx object, the base's methods", plain~describe == "Plain is 26" & \plain~isA(.MyCar)

-- held by JavaScript alone, then by Rexx again (no .js~detach: the
-- collectors release a pair; js-extend-gc.rex, with --expose-gc)
d = .MyCar~new("Kept", 2016)
js["keptCar"] = d
drop d
d = js["keptCar"]
call check "held by JavaScript alone, it comes back as itself", d~isA(.MyCar)
call check "and its overrides still run", d~describe == "Kept is 11"
call check "JavaScript calls them too", mk~call(.nil, "return () => keptCar.describe()")~call(.nil) == "Kept is 11"

-- errors
do
  .js~extend(.MyCar, "Car")
  call check "extending twice is an error", .false
catch c = syntax
  call check "extending twice is an error", c~code == 98.900
end
do
  .js~extend(.NotJs, "Car")
  call check "a class that is not a JSObject is refused", .false
catch c = syntax
  call check "a class that is not a JSObject is refused", c~message~pos("JSObject") > 0
end
do
  .js~extend(.Lone, "NoSuchClassAnywhere")
  call check "an unknown base is an error", .false
catch c = syntax
  call check "an unknown base is an error", c~code == 98.900
end
do
  .js~extend(.Lone, js~Math)
  call check "a base that is not a class is an error", .false
catch c = syntax
  call check "a base that is not a class is an error", c~message~pos("not a class") > 0
end

say
say .ok "passed," .bad "failed"
exit .bad > 0

check: procedure
  use arg name, ok
  if ok then do; .local~ok += 1; say "ok   " name; end
  else do; .local~bad += 1; say "FAIL " name; end
  return

::requires "js.cls"

::class MyCar subclass JSObject
::attribute inits get
::attribute lastSet get
::attribute failNext set
::method init
  expose inits
  use arg name, year
  inits = 0
  self~init:super(name, year)
  inits += 1
::method age
  expose failNext
  if failNext == 1 then do
    failNext = 0
    return 1 + "no number"
  end
  return self~age:super + 1
::method baseAge
  return self~age:super
::method kind                       -- called by Car's constructor
  return "rexx kind of" self["name"]
::method label                      -- the getter
  return "<"self["name"]">"
::method superLabel
  return self~label:super
::method "LABEL="                   -- the setter
  expose lastSet
  use arg v
  lastSet = v
  self~"LABEL=":super(v~upper)

::class SportsCar subclass MyCar
::method kind
  return "fast" self~kind:super

::class Greeter subclass JSObject
::method greetMe
  use arg who
  return "hola" who

::class NotJs
::class Lone subclass JSObject

/* js-booleans.rex: booleans across the JavaScript bridge (.LogicalWrapper, */
/* logicalwrapper.cls), in the realm where Rexx runs: the worker's in the   */
/* browser, Node's under Node.  A .LogicalWrapper goes to JavaScript as a   */
/* boolean, and a JavaScript boolean comes to Rexx as .LogicalWrapper~true  */
/* or .LogicalWrapper~false.                                                */
/* Prints one line per check; exits 1 if any fails.                         */
.local~ok = 0; .local~bad = 0
.local~fn = .js~Function~new("args", "body", "return new Function(...args.split(','), body)")
show = F("x", "return typeof x + ' ' + x")
id = F("x", "return x")

-- Rexx to JavaScript
call check ".LogicalWrapper~true is true", show~call(.nil, .LogicalWrapper~true) == "boolean true"
call check ".LogicalWrapper~false is false", show~call(.nil, .LogicalWrapper~false) == "boolean false"
call check ".js~true, .js~false are .LogicalWrapper's", .js~true == .LogicalWrapper~true & .js~true~isA(.LogicalWrapper) & -
  .js~false~isA(.LogicalWrapper) & .js~false~value == 0
call check ".js~bool(a > b) is .LogicalWrapper~of", .js~bool(3 > 2) == .LogicalWrapper~true & show~call(.nil, .js~bool(2 > 3)) == "boolean false"
call check ".js~box('BOolean', x) too", .js~box("bo", 1)~isA(.LogicalWrapper) & show~call(.nil, .js~box("Boolean", 0)) == "boolean false"
do
  x = .js~bool("true")
catch syntax
end
call check ".js~bool takes a Rexx logical value only (34.901)", condition("O")~code == "34.901"
call check ".true is still the string 1", show~call(.nil, .true) == "string 1"
call check "a subclass of .LogicalWrapper is a boolean too", show~call(.nil, .MyBool~false) == "boolean false"
call check "json.cls's .JSONBoolean is one", show~call(.nil, .json~true) == "boolean true" & -
  show~call(.nil, .json~false) == "boolean false"
call check "and what json.cls reads", F("o", "return typeof o.a + ' ' + o.a")~call(.nil, .json~new~fromJSON('{"a": true}')) == "boolean true"
call check ".LogicalWrapper made in Rexx is .js~true", .LogicalWrapper~of(1)~identityHash == .js~true~identityHash
d = .directory~new; d["on"] = .LogicalWrapper~true; d["off"] = .LogicalWrapper~false
call check "inside a Directory, as JSON", F("o", "return JSON.stringify(o)")~call(.nil, d) == '{"off":false,"on":true}' | -
  F("o", "return JSON.stringify(o)")~call(.nil, d) == '{"on":true,"off":false}'
call check "inside an Array", F("a", "return a.map((x) => typeof x).join()")~call(.nil, .array~of(.js~true, 1)) == "boolean,string"

-- JavaScript to Rexx
t = F("", "return true")~call(.nil); f = F("", "return false")~call(.nil)
call check "true comes as .LogicalWrapper~true", t~isA(.LogicalWrapper) & t == .LogicalWrapper~true & t~class == .LogicalWrapper
call check "false comes as .LogicalWrapper~false", f~isA(.LogicalWrapper) & f~value == 0
call check "the very instances", .LogicalWrapper~true~identityHash == t~identityHash
ok = 0; if t then ok = 1; if f then ok = 0
call check "IF takes them", ok == 1
call check "they are 1 and 0 for Rexx", t == 1 & f = 0 & t + f == 1 & \f & (t & \f) & datatype(t, "O")
s.t = "yes"; s.1 = "one"
call check "as a stem tail, 1", s.t == "one"
call check "round trip: a JavaScript boolean stays one", show~call(.nil, id~call(.nil, .js~false)) == "boolean false"
a = F("", "return [true, false, 1]")~call(.nil)~makeArray
call check "in an array made a Rexx Array", a[1]~isA(.LogicalWrapper) & a[2]~isA(.LogicalWrapper) & \a[3]~isA(.LogicalWrapper)
o = .js~newObject("x", 1)
call check "~js.hasProperty gives one", o~js.hasProperty("x")~isA(.LogicalWrapper) & o~js.hasProperty("x") & \o~js.hasProperty("y")
call check "arguments of a call of Rexx", F("o", "return o.kind(true, false, 1)")~call(.nil, .Thing~new) == "LogicalWrapper LogicalWrapper String"
call check ".js~unbox(.LogicalWrapper) is its value, a string", .js~unbox(.LogicalWrapper~true) == 1 & .js~unbox(.LogicalWrapper~true)~isA(.String)
call check ".js~unbox(new Boolean(false)) is 0", .js~unbox(F("", "return new Boolean(false)")~call(.nil)) == "0"

say
say .ok "passed," .bad "failed"
exit .bad > 0

F: procedure                        -- F(params, body): a JavaScript function
  return .fn~call(.nil, arg(1), arg(2))

check: procedure
  parse arg what, ok
  if ok == 1 then do; .local~ok += 1; say "ok  " what; end
  else do; .local~bad += 1; say "FAIL" what; end
  return

::class MyBool subclass LogicalWrapper

::class Thing
::method kind
  r = ""
  do a over arg(1, "A")
    r = r a~class~id
  end
  return r~strip

::requires "js.cls"

::requires "json.cls"

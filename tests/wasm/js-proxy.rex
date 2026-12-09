/* js-proxy.rex: tests of Rexx objects in JavaScript (RexxProxy,           */
/* wasm/js-realm.js), in the realm where Rexx runs: the worker's in the     */
/* browser, Node's under Node.  Prints one line per check; exits 1 if any   */
/* fails.                                                                   */
.local~ok = 0; .local~bad = 0
js = .js
.local~fn = js~Function~new("args", "body", "return new Function(...args.split(','), body)")

acct = .Account~new(100)

typeOf = F("o", "return typeof o + ' ' + (o instanceof RexxProxy)")
call check "a Rexx object is a RexxProxy in JavaScript", typeOf~call(.nil, acct) == "object true"
call check "strings still go as strings", F("o", "return typeof o")~call(.nil, "abc") == "string"
call check "numbers too (5 is an integer object inside Rexx)", F("o", "return typeof o")~call(.nil, 5) == "string"
call check "Arrays still go as copies", F("o", "return Array.isArray(o) + ' ' + o.length")~call(.nil, .array~of(1, 2)) == "true 2"

call check "direct call: o.deposit(50) sends DEPOSIT", F("o", "return o.deposit(50)")~call(.nil, acct) == 150
call check "sendMessage(name, args)", F("o", "return o.sendMessage('deposit', [10])")~call(.nil, acct) == 160
call check "sendMessage0..5", F("o", "return o.sendMessage0('balance') + '/' + o.sendMessage2('sum', 3, 4)")~call(.nil, acct) == "160/7"
call check "a method with no result gives undefined", F("o", "return o.nothing() === undefined")~call(.nil, acct) == 1
call check "arguments: JavaScript objects arrive as JSObjects", -
  F("o", "return o.kindOf({a: 1}, [1], null, undefined, 5)")~call(.nil, acct) == "JSObject JSObject nil undefined 5"

-- identity, both ways
same = F("a, b", "return a === b")
call check "identity: the same Rexx object is the same proxy", same~call(.nil, acct, acct) == 1
keep = F("o", "globalThis.kept = o; return o")
call check "round trip: the proxy comes back as the Rexx object", keep~call(.nil, acct) == acct
call check "round trip later, from a JavaScript variable", js~kept == acct
call check "kept and given again: still the same proxy", F("o", "return o === globalThis.kept")~call(.nil, acct) == 1

-- the string
call check "String(o) is the Rexx object's string", F("o", "return String(o) + '|' + `${o}`")~call(.nil, acct) == "an Account of 160|an Account of 160"
call check "o.string() asks Rexx now", F("o", "return o.string()")~call(.nil, acct) == "an Account of 160"
el = js~Object~new
el["text"] = acct
call check "a JavaScript property set to it holds the proxy", el["text"] == acct

-- classes: JavaScript makes Rexx objects
mk = F("C", "const a = C.new(7); return a.deposit(1)")
call check "a class: C.new(7) in JavaScript", mk~call(.nil, .Account) == 8
call check "a new object comes back as itself", F("C", "return C.new(3)")~call(.nil, .Account)~class == .Account

-- conditions
err = F("o", "try { o.deposit('lots'); return 'no error' } catch (e) { return e.name + ' ' + (e instanceof RexxError) + ' ' + e.message }")
r = err~call(.nil, acct)
call check "a condition is a RexxError", r~word(1) == "RexxError" & r~word(2) == "true" & r~pos("Error 41") > 0
r = F("o", "try { o.noSuchMethod(); return 'no error' } catch (e) { return e.message }")~call(.nil, acct)
call check "an unknown message is Error 97", r~pos("Error 97") > 0

-- sendMessageScope
s = .Savings~new(10)
call check "the subclass's method", F("o", "return o.describe()")~call(.nil, s) == "savings 10"
call check "sendMessageScope: from the superclass", F("o, C", "return o.sendMessageScope('describe', C)")~call(.nil, s, .Account) == "account 10"
r = F("o", "try { o.sendMessageScope('describe', 'x'); return 'no error' } catch (e) { return e.name }")~call(.nil, s)
call check "sendMessageScope: the scope must be a class", r == "TypeError"

-- not a property bag; not a thenable
r = F("o", "try { o.x = 1; return 'no error' } catch (e) { return e.name }")~call(.nil, acct)
call check "setting a property is a TypeError", r == "TypeError"
call check "not a thenable: a Promise of it resolves to it", js~Promise~resolve(acct)~await == acct
call check "a function obtained twice is the same", F("o", "return o.deposit === o.deposit")~call(.nil, acct) == 1

-- JavaScript keeps a list of Rexx objects and works with them
list = js~newArray(.Account~new(5), .Account~new(1), .Account~new(3))
sorted = F("l", "return l.sort((a, b) => a.balance() - b.balance()).map((a) => a.balance()).join(',')")
call check "JavaScript sorts Rexx objects by a Rexx method", sorted~call(.nil, list) == "1,3,5"

-- JavaScript calls on its own (a timer): on a thread of its own
later = .Account~new(0)
F("o", "setTimeout(() => o.deposit(42), 5)")~call(.nil, later)
do 100 while later~balance == 0; call SysSleep 0.02; end
call check "a timer calls a Rexx object's method", later~balance == 42

-- passing a Rexx object to JavaScript is no use of it as a string: a NOSTRING
-- trap of the caller does not fire
call check "an object passed to JavaScript raises no NOSTRING", noString() == "object"

say
say .ok "passed," .bad "failed"
exit .bad > 0

noString: procedure
  do
    return F("x", "return typeof x")~call(.nil, .object~new)
  catch nostring
    return "NOSTRING"
  end

F: procedure                        -- F(params, body): a JavaScript function
  return .fn~call(.nil, arg(1), arg(2))

check: procedure
  use arg name, ok
  if ok then do; .local~ok += 1; say "ok   " name; end
  else do; .local~bad += 1; say "FAIL " name; end
  return

::requires "js.cls"

::class Account
::attribute balance get
::method init
  expose balance
  use strict arg balance
::method deposit
  expose balance
  use strict arg amount
  balance += amount
  return balance
::method sum
  use arg a, b
  return a + b
::method nothing
  return
::method kindOf
  out = ""
  do i = 1 to arg()
    a = arg(i)
    select
      when a~isA(.JSObject) then out ||= " JSObject"
      when a == .nil then out ||= " nil"
      when a == .js~undefined then out ||= " undefined"
      otherwise out ||= " "a
    end
  end
  return out~strip
::method describe
  expose balance
  return "account" balance
::method string
  expose balance
  return "an Account of" balance

::class Savings subclass Account
::method describe
  expose balance
  return "savings" self~balance

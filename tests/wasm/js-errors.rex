/* js-errors.rex: tests of errors and text across the JavaScript bridge      */
/* (wasm/js-realm.js, wasm/web-js.cpp), in the realm where Rexx runs: the    */
/* worker's in the browser, Node's under Node.  A Rexx condition in          */
/* JavaScript (RexxError and its fields, cause), a JavaScript exception in   */
/* Rexx (condition("O")~additional), and strings that are not text (not      */
/* UTF-8, lone surrogates).  Prints one line per check; exits 1 if any      */
/* fails.                                                                    */
.local~ok = 0; .local~bad = 0
.local~fn = .js~Function~new("args", "body", "return new Function(...args.split(','), body)")
o = .Thing~new

-- A Rexx condition in JavaScript: a RexxError with the condition's fields
fields = F("o", "try { o.add('lots'); return 'no error' } catch (e) {" -
  "return [e.name, e instanceof Error, e.condition, e.code, typeof e.rc, e.rc, typeof e.line, e.line > 0," -
  "typeof e.errorText, e.errorText.length > 0, typeof e.program, e.program.length > 0," -
  "typeof e.traceback, e.traceback.includes('*-*'), 'cause' in e, e.message.startsWith('Error 41.1: ')].join(' ') }")
r = fields~call(.nil, o)
call check "a condition is a RexxError, an Error", r~word(1) == "RexxError" & r~word(2) == "true"
call check "condition, code (a string), rc (a number)", r~subword(3, 4) == "SYNTAX 41.1 number 41"
call check "line, a number", r~subword(7, 2) == "number true"
call check "errorText, program: strings", r~subword(9, 4) == "string true string true"
call check "traceback: the lines, as Rexx shows them", r~subword(13, 2) == "string true"
call check "no cause for a condition of Rexx's own", r~word(15) == "false"
call check "the message is as it was", r~word(16) == "true"
r = F("o", "try { o.add('lots') } catch (e) { return e.traceback.split('\n').length + ' ' + e.line }")~call(.nil, o)
call check "the traceback has a line per level", r~word(1) >= 1 & datatype(r~word(2), "W")
r = F("o", "try { o.mine(); return 'no error' } catch (e) { return e.code + ' ' + ('cause' in e) }")~call(.nil, o)
call check "a 98.900 raised by Rexx: no cause", r == "98.900 false"
r = F("o", "try { o.halt(); return 'no error' } catch (e) { return e.name + ' ' + e.condition + ' ' + e.code }")~call(.nil, o)
call check "a HALT nobody traps arrives as SYNTAX 4.1", r == "RexxError SYNTAX 4.1"

-- Through Rexx and back: the JavaScript exception is the RexxError's cause
r = F("o", "const err = new TypeError('from JS');" -
  "try { o.callBack(() => { throw err; }); return 'no error' } catch (e) {" -
  "return [e.name, e.code, e.cause === err, e.cause instanceof TypeError].join(' ') }")~call(.nil, o)
call check "round trip: cause is the very object thrown", r == "RexxError 98.900 true true"
r = F("o", "try { o.callBack(() => { throw 42; }) } catch (e) { return typeof e.cause + ' ' + e.cause }")~call(.nil, o)
call check "round trip: a thrown primitive comes back as its string", r == "string 42"
r = F("o", "const err = new RangeError('deep');" -
  "try { o.callBack(() => o.callBack(() => { throw err; })) } catch (e) {" -
  "return [e.code, e.cause === err].join(' ') }")~call(.nil, o)
call check "round trip twice: still the very object thrown, no chain", r == "98.900 true"
r = F("o", "const err = new TypeError('trapped');" -
  "try { o.propagate(() => { throw err; }) } catch (e) { return (e.cause === err) + '' }")~call(.nil, o)
call check "round trip through RAISE PROPAGATE", r == "true"

-- Through JavaScript and back: a Rexx condition that JavaScript lets through
-- is raised again as itself, not as a JavaScript error
do
  o~add("lots")
catch syntax
end
direct = condition("O")~code condition("O")~additional[1]
r = errorOf(F("o", "o.add('lots')"), .array~of(.nil, o))
call check "back to Rexx: the condition itself (41.1, the same message)", r == direct & r~word(1) == "41.1"
r = errorOf(F("o", "o.mine()"), .array~of(.nil, o))
call check "back to Rexx: a 98.900 of Rexx's own, as it was", r == "98.900 a Rexx error of its own"
r = errorOf(F("o", "try { o.add('lots') } catch (e) { throw e }"), .array~of(.nil, o))
call check "back to Rexx: caught and thrown again, still itself", r == direct
do
  o~descr
catch syntax
end
c = condition("O"); direct = c~code "|" c~description "|" c~additional[1] "|" c~result
do
  F("o", "o.descr()")~call(.nil, o)
catch c = syntax
end
call check "back to Rexx: its description and result too", -
  c~code "|" c~description "|" c~additional[1] "|" c~result == direct & direct == "98.900 | my description | given | 5"
-- any other condition reaches the caller's trap as without JavaScript in between
.local~userTrapped = ""
call userThroughJs o
-- (RESULT: RAISE ... RETURN 7 fills it for every condition since ooRexx r13522, #2174)
call check "a USER condition through JavaScript: the caller's SIGNAL ON, as itself", -
  .local~userTrapped == "USER MINE | the description | two | 7"
call check "... and JavaScript is not left waiting: it was told, and goes on", -
  .js~Promise~resolve(5)~await == 5 & .js~lastSignalled~pos("went past this call") > 0
call check "... and meanwhile a further call of Rexx from JavaScript is refused, not run", -
  .js~secondCall~pos("no Rexx code runs on this thread") > 0
call on user mine name callOnUser
r = F("o", "return 'JavaScript went on: ' + o.user()")~call(.nil, o)
call off user mine
call check "a USER condition through JavaScript: the caller's CALL ON, then JavaScript goes on", -
  .local~userTrapped == "CALL ON the description" & r == "JavaScript went on: 7"
call check "an untrapped USER condition: nothing, JavaScript gets the result", -
  F("o", "return o.user()")~call(.nil, o) == 7
-- NOTREADY, ERROR and FAILURE the same; ERROR's and FAILURE's RC too (a
-- CALL ON ERROR trap sets RC, as for a RAISE ERROR with no JavaScript between)
cases = .array~of( -
  .array~of("NOTREADY", "NOTREADY | the description | The NIL object", "CALL ON NOTREADY JavaScript went on: 8 | none", 8), -
  .array~of("ERROR", "ERROR | the description | 5", "CALL ON ERROR JavaScript went on: 9 | 5", 9), -
  .array~of("FAILURE", "FAILURE | the description | 6", "CALL ON FAILURE JavaScript went on: 10 | 6", 10))
do k over cases
  call check k[1] "through JavaScript: the caller's SIGNAL ON, as itself (RC too)", condSignalOn(o, k[1]) == k[2]
  call check k[1] "through JavaScript: the caller's CALL ON, then JavaScript goes on", condCallOn(o, k[1]) == k[3]
  call check k[1] "through JavaScript, untrapped: nothing, JavaScript gets the result", -
    F("o,c", "return o.raises(c)")~call(.nil, o, k[1]) == k[4]
end
-- a HALT that the Rexx code JavaScript called does not trap reaches
-- JavaScript as SYNTAX 4.1; let through, it is a HALT again, raised as
-- RAISE HALT would (RaiseCondition), the call giving .nil
halts = F("o", "o.halts(); return 'JavaScript went on'")
call check "a HALT through JavaScript: the caller's SIGNAL ON HALT", haltSignalOn(halts, o) == "HALT"
call check "... the caller's CALL ON HALT, at the call (the call gave .nil)", -
  haltCallOn(halts, o) == "HALT The NIL object"
call check "... CALL ON HALT has run when the clause of the call ends", -
  haltCallOnAtCall(halts, o) == "HALT The NIL object"
call check "... untrapped: SYNTAX 4.1", haltUntrapped(halts, o) == "4.1"
-- a CATCH clause of a block in the caller, as its SIGNAL ON: USER, NOTREADY,
-- ERROR, FAILURE (with RC) and HALT, the call of JavaScript abandoned
do k over .array~of("USER MINE | the description | The NIL object", "NOTREADY | the description | The NIL object", -
                    "ERROR | the description | 5", "FAILURE | the description | 6")
  call check k~word(1) "through JavaScript: the caller's CATCH, as itself (RC too)", condCatch(o, k~word(1)) == k
end
call check "a HALT through JavaScript: the caller's CATCH HALT", haltCatch(halts, o) == "HALT"
do
  F("o", "o.callBack(() => { throw new TypeError('inner') })")~call(.nil, o)
catch syntax
end
a = condition("O")~additional
call check "back to Rexx twice: the JavaScript exception, [2] the TypeError", -
  a[1] == "JavaScript error: TypeError: inner" & a[2]~isA(.JSObject) & a[2]~message == "inner"
r = errorOf(F("", "throw new RexxError('made in JavaScript')"), .array~of(.nil))
call check "a RexxError JavaScript made itself: a JavaScript error", r == "98.900 JavaScript error: RexxError: made in JavaScript"

-- A JavaScript exception in Rexx: additional [1] message, [2] what was thrown, [3] its stack
do
  F("", "throw new TypeError('boom')")~call(.nil)
catch c = syntax
end
call check "a JavaScript exception: SYNTAX 98.900", c~code == "98.900"
a = c~additional
call check "additional[1]: the message", a[1] == "JavaScript error: TypeError: boom"
call check "additional[2]: the thrown object", a[2]~isA(.JSObject) & a[2]~message == "boom"
call check "additional[3]: its stack, as text", a~items == 3 & a[3]~isA(.String) & a[3]~length > 0
do
  F("", "throw 42")~call(.nil)
catch syntax
end
a = condition("O")~additional
call check "a thrown primitive: no stack, two items", a~items == 2 & a[2] == 42
do
  .js~Promise~reject(.js~Error~new("rejected"))~await
catch syntax
end
a = condition("O")~additional
call check "a rejected Promise: the stack too", a~items == 3 & a[2]~message == "rejected"

-- User code that converting a value runs (an Array subclass's SUPPLIER or
-- DIMENSIONS, a String subclass's MAKESTRING, a Directory subclass's
-- SUPPLIER): a SYNTAX it raises stops the conversion.  A callback's result:
-- the call's RexxError in JavaScript, as one its method raised; an argument
-- for JavaScript: JavaScript is not called, the caller gets the condition
do k over "supplier", "dimensions", "makestring", "dirsupplier", "next"
  r = F("o,k", "try { o.badValue(k); return 'no error' } catch (e) {" -
    "return [e.name, e.code, e.message.includes('from ' + k)].join(' ') }")~call(.nil, o, k)
  call check "a callback's result whose conversion raises (" || k || "): the call's RexxError", -
    r == "RexxError 93.900 true"
end
r = errorOf(F("o", "try { o.badValue('supplier') } catch (e) { return 'caught' }"), .array~of(.nil, o))
call check "... and nothing is raised in the Rexx code that called JavaScript", r == "no error"
r = errorOf(F("o", "o.badValue('makestring')"), .array~of(.nil, o))
call check "... let through by JavaScript, it is itself in Rexx", r == "93.900 from makestring"
x = F("", "globalThis.argRan = 'no'")~call(.nil)
r = errorOf(F("x", "globalThis.argRan = 'yes'"), .array~of(.nil, o~badValue("supplier")))
call check "an argument whose conversion raises: the caller gets the condition", r == "93.900 from supplier"
call check "... and JavaScript was not called", F("", "return globalThis.argRan")~call(.nil) == "no"
call check "... and the thread goes on", .js~Promise~resolve(5)~await == 5
do
  F("x", "return 1")~call(.nil, o~badValue("supplierdescr"))
catch c = syntax
end
call check "... with its description and result", -
  c~code "|" c~description "|" c~additional[1] "|" c~result == "93.900 | supplier's description | from supplier | 6"

-- A SUPPLIER of its own that answers no Supplier (a string, nothing):
-- 98.994, as DO WITH INDEX ... ITEM ... OVER in plain Rexx
do k over "nosupplier", "nosupplier2"
  r = F("o,k", "try { o.badValue(k); return 'no error' } catch (e) { return e.name + ' ' + e.code }")~call(.nil, o, k)
  call check "a callback's result whose SUPPLIER answers no Supplier (" || k || "): RexxError 98.994", -
    r == "RexxError 98.994"
end
r = errorOf(F("x", "return 1"), .array~of(.nil, o~badValue("nosupplier")))
call check "an argument whose SUPPLIER answers no Supplier: the caller gets 98.994", r~word(1) == "98.994"
-- A property name whose MAKESTRING raises: the caller gets the condition
call check "a property name whose MAKESTRING raises (get): the caller gets it", nameError("get") == "93.900 from name"
call check "a property name whose MAKESTRING raises (set): the caller gets it", nameError("set") == "93.900 from name"

-- Text: a Rexx string goes to JavaScript as UTF-8 text
call check "UTF-8 goes as text", F("s", "return s.length + ' ' + s.codePointAt(0)")~call(.nil, "c3a9"x) == "1 233"
call check "UTF-8 comes back the same", F("s", "return s")~call(.nil, "e282ac"x) == "e282ac"x
r = errorOf(F("s", "return s"), .array~of(.nil, "ff"x))
call check "not UTF-8: SYNTAX 23.900, not U+FFFD", r~left(6) == "23.900" & -
  r~pos("argument 2 is not valid UTF-8 (byte 1 is 'FF'x)") > 0 & r~pos(".js~bytes") > 0
do
  x = F("s", "return s")~call(.nil, "ff"x)
catch c = syntax
end
call check "an invalid data string, not a JavaScript error: only the message", -
  c~errortext == "Invalid data string." & c~additional~items == 1 & c~additional[1]~left(8) == "argument"
r = errorOf(F("s", "return s"), .array~of(.nil, "abc" || "c3"x))
call check "a truncated sequence: the byte where it fails", r~pos("argument 2 is not valid UTF-8 (byte 4 is 'C3'x)") > 0
r = errorOf(F("s", "return s"), .array~of(.nil, "eda080"x))
call check "an encoded surrogate is not UTF-8", r~pos("(byte 1 is 'ED'x)") > 0
d = .directory~new; d["k"] = "x" || "80"x
r = errorOf(F("d", "return d"), .array~of(.nil, d))
call check "inside a Directory: the item named", r~pos('the item at "k" of argument 2 is not valid UTF-8') > 0
r = errorOf(F("a", "return a"), .array~of(.nil, .array~of("ok", "fe"x)))
call check "inside an Array: the item named", r~pos("item 2 of argument 2 is not valid UTF-8") > 0
do
  x = .js~Object~new; x["p" || "ff"x] = 1
catch syntax
end
call check "a property name", condition("O")~additional[1]~pos("the name is not valid UTF-8") > 0
call check ".js~bytes passes the bytes", F("b", "return b.constructor.name + ' ' + b[0]")~call(.nil, .js~bytes("ff"x)) == "Uint8Array 255"
hexOf = F("b", "return b.length + ':' + Array.from(b).map(x => x.toString(16).padStart(2, '0')).join('')")
call check ".js~bytes passes 00 bytes (first)", hexOf~call(.nil, .js~bytes("00616263"x)) == "4:00616263"
call check ".js~bytes passes 00 bytes (inside, last)", hexOf~call(.nil, .js~bytes("610062ff00"x)) == "5:610062ff00"
call check "a Rexx object's string may be any bytes (RexxProxy)", F("o", "return typeof o")~call(.nil, .Bytes~new) == "object"

-- A JavaScript string comes to Rexx as UTF-8: it must be well-formed
call check "a surrogate pair comes as UTF-8", F("", "return '😀'")~call(.nil) == "f09f9880"x
r = errorOf(F("", "return 'ab\uD800'"), .array~of(.nil))
call check "a lone surrogate: SYNTAX 23.900", r~left(6) == "23.900" & r~pos("code unit 3 is a lone surrogate, U+D800") > 0
do
  x = F("", "return ['ok', '\uDC00']")~call(.nil)~makeArray
catch syntax
end
call check "a lone low surrogate in an array made a Rexx Array", -
  condition("O")~additional[1]~pos("code unit 1 is a lone surrogate, U+DC00") > 0
r = F("o", "try { o.add('\uD800'); return 'no error' } catch (e) { return e.name + ' ' + (e instanceof RexxError) }")~call(.nil, o)
call check "an argument for Rexx with a lone surrogate: a TypeError in JavaScript", r == "TypeError false"
r = F("o", "try { o.binary(); return 'no error' } catch (e) { return e.name + ' ' + e.message }")~call(.nil, o)
call check "a result for JavaScript that is not UTF-8: a TypeError", r~word(1) == "TypeError" & -
  r~pos("the result is not valid UTF-8") > 0

-- description and thrown: a RexxError has the condition's DESCRIPTION, when
-- it is not empty, and its THROWN entry as a boolean (THROW, ooRexx r13541)
r = F("o", "try { o.descr() } catch (e) { return [e.description, typeof e.thrown, e.thrown].join('|') }")~call(.nil, o)
call check "description, and thrown false for a raised condition", r == "my description|boolean|false"
r = F("o", "try { o.add('lots') } catch (e) { return ('description' in e) + ' ' + e.thrown }")~call(.nil, o)
call check "no description when the condition's is empty", r == "false false"
r = F("o", "try { o.throws() } catch (e) { return [e.name, e.condition, e.description, e.thrown, 'code' in e, e.message].join('|') }")~call(.nil, o)
call check "a thrown USER condition in JavaScript: its fields, thrown true", -
  r == "RexxError|USER BADCONFIG|no port|true|false|condition USER BADCONFIG thrown in THROWS: no port", r
r = F("o", "try { o.throwsSyntax() } catch (e) { return [e.condition, e.code, e.thrown].join('|') }")~call(.nil, o)
call check "THROW SYNTAX: thrown true", r == "SYNTAX|40.1|true", r
-- a thrown condition that JavaScript lets through is thrown again as itself
r = ""
do
  F("o", "o.throws()")~call(.nil, o)
catch c = user badConfig
  r = c~description "|" c~thrown "|" c~additional~makeString("L", ",")
end
call check "back to Rexx: a thrown condition, thrown again as itself", r == "no port | 1 | 1,2", r
r = ""
do
  F("o", "try { o.throws() } catch (e) { throw e }")~call(.nil, o)
catch c = user badConfig
  r = c~description "|" c~thrown
end
call check "back to Rexx: caught and thrown again in JavaScript, still itself", r == "no port | 1", r
r = ""
do
  call twoLevels F("o", "return () => o.throws()")~call(.nil, o)
catch c = user badConfig
  r = c~description "|" c~thrown
end
call check "back to Rexx: it goes on from caller to caller (two Rexx levels above JavaScript)", r == "no port | 1", r

-- RexxError.throwing(condition, rc, description, additional): JavaScript
-- throws a Rexx condition, as THROW does (the Throw() API, ooRexx r13546)
r = thrownBy(F("", "throw RexxError.throwing('user badConfig', { description: 'no port', additional: [1, 'two', {a: 1}] })"))
call check "throwing: USER with description and additional (an Array: a Rexx Array of its items)", -
  r == "USER BADCONFIG|.nil|no port|1|[1,two,a JSOBJECT]", r
r = thrownBy(F("", "throw RexxError.throwing('USER   other', undefined, 'by position', ['x'])"))
call check "throwing: the arguments by position, THROW's order; the name as THROW has it", -
  r == "USER OTHER|.nil|by position|1|[x]", r
r = thrownBy(F("", "throw RexxError.throwing('ERROR', 12)"))
call check "throwing: ERROR with its rc", r == "ERROR|12||1|.nil", r
r = thrownBy(F("", "throw RexxError.throwing('failure', { rc: -3, description: 'bad' })"))
call check "throwing: FAILURE, rc and description named", r == "FAILURE|-3|bad|1|.nil", r
r = ""
do
  F("", "throw RexxError.throwing('syntax', '40.1', undefined, ['FOO'])")~call(.nil)
catch c = syntax
  r = c~code "|" c~thrown "|" c~message
end
call check "throwing: SYNTAX with its code and substitution values", -
  r == '40.1 | 1 | External routine "FOO" failed.', r
r = thrownBy(F("", "throw RexxError.throwing('HALT', { description: 'stop' })"))
call check "throwing: HALT with a description", r == "HALT|.nil|stop|1|.nil", r
r = thrownBy(F("", "throw RexxError.throwing('NOTREADY', null, 'stream', 'one thing')"))
call check "throwing: an additional that is not an Array goes as a value", r == "NOTREADY|.nil|stream|1|one thing", r
r = thrownCode(F("", "throw RexxError.throwing('nonsense')")) thrownCode(F("", "throw RexxError.throwing('user x', 5)"))
call check "throwing: what THROW would not take is the Throw API's error", -
  r == "93.979 93.981", r
r = F("", "try { throw RexxError.throwing('user x', { description: 'd' }) } catch (e) {" -
  "return [e instanceof RexxError, e instanceof Error, e.condition, e.description, e.thrown, e.message].join('|') }")~call(.nil)
call check "throwing: in JavaScript, a RexxError with the condition's fields", -
  r == "true|true|USER X|d|true|condition USER X thrown: d", r
r = thrownBy(F("", "throw new RexxError('made by hand')"))
call check "a RexxError made with new stays a JavaScript error", r~left(13) == "SYNTAX|98||0|" & r~pos("JavaScript error: RexxError: made by hand") > 0, r
r = ""
do
  call twoLevels F("", "throw RexxError.throwing('user deep', { description: 'two up' })")
catch c = user deep
  r = c~description c~thrown
end
call check "throwing: caught two Rexx levels above the call", r == "two up 1", r
r = ""
do
  F("o,f", "return o.callBack(f)")~call(.nil, o, F("", "throw RexxError.throwing('user nested', { description: 'inner' })"))
catch c = user nested
  r = c~description c~thrown
end
call check "throwing: through Rexx and JavaScript (Rexx, JavaScript, Rexx, JavaScript throws)", r == "inner 1", r
r = F("o,f", "try { o.callBack(f) } catch (e) { return [e.condition, e.description, e.thrown].join('|') }")~call(.nil, o, -
  F("", "throw RexxError.throwing('user nested', { description: 'inner' })"))
call check "throwing: back in JavaScript through Rexx, a thrown condition", r == "USER NESTED|inner|true", r
r = ""
do
  F("", "return Promise.reject(RexxError.throwing('user later', { description: 'async' }))")~call(.nil)~await
catch c = user later
  r = c~description c~thrown
end
call check "throwing: a Promise rejected with it, under AWAIT", r == "async 1", r
thrower = F("", "throw RexxError.throwing('user loop', { description: 'x', additional: [1, 2, 3] })")
n = 0
do 2000
  do; thrower~call(.nil); catch user loop; n += 1; end
end
call check "throwing: 2000 times in a loop", n == 2000, n

say
say .ok "passed," .bad "failed"
exit .bad > 0

F: procedure                        -- F(params, body): a JavaScript function
  return .fn~call(.nil, arg(1), arg(2))

userThroughJs: procedure            -- SIGNAL ON USER MINE around a call of JavaScript that raises it
  use arg o
  signal on user mine name userSignalled
  F("o", "try { o.user() } catch (e) { globalThis.lastSignalled = e.message;" -
    "try { o.add(1); globalThis.secondCall = 'ran' } catch (e2) { globalThis.secondCall = e2.message } throw e }")~call(.nil, o)
  return
userSignalled:
  c = condition("O")
  r = c~result; if r == .nil then r = "(none)"
  .local~userTrapped = c~condition "|" c~description "|" c~additional[2] "|" r
  return

callOnUser:
  .local~userTrapped = "CALL ON" condition("D")
  return

condCatch: procedure                -- a CATCH clause for c around a call of JavaScript whose Rexx code raises c
  use arg o, c
  do
    if c == "USER" then r = F("o", "return o.user()")~call(.nil, o)
    else r = F("o,c", "return o.raises(c)")~call(.nil, o, c)
    return "not caught:" r
  catch k = user mine, notready, error, failure
    return k~condition "|" k~description "|" k~rc
  end

haltCatch: procedure                -- a CATCH clause for HALT around f~call(.nil, o)
  use arg f, o
  do
    r = f~call(.nil, o)
    return "not caught:" r
  catch halt
    return condition("C")
  catch c = syntax
    return "SYNTAX" c~code
  end

condSignalOn: procedure             -- SIGNAL ON c around a call of JavaScript whose Rexx code raises c
  use arg o, c                      -- (no INTERPRET "SIGNAL ON": it can set the trap in the caller)
  select
    when c == "NOTREADY" then signal on notready name condSignalled
    when c == "ERROR" then signal on error name condSignalled
    otherwise signal on failure name condSignalled
  end
  F("o,c", "return o.raises(c)")~call(.nil, o, c)
  return "not trapped"
condSignalled:
  return condition("C") "|" condition("D") "|" condition("O")~rc

condCallOn: procedure               -- CALL ON c: the handler runs, JavaScript goes on; and RC
  use arg o, c
  .local~condCalled = ""
  rc = "none"
  select
    when c == "NOTREADY" then call on notready name condCalledOn
    when c == "ERROR" then call on error name condCalledOn
    otherwise call on failure name condCalledOn
  end
  r = F("o,c", "return 'JavaScript went on: ' + o.raises(c)")~call(.nil, o, c)
  nop
  return .local~condCalled r "|" rc
condCalledOn:
  .local~condCalled = "CALL ON" condition("C")
  return

haltSignalOn: procedure            -- SIGNAL ON HALT around f~call(.nil, o)
  use arg f, o
  signal on halt name hs
  do
    r = f~call(.nil, o)
    return "no condition:" r
  catch syntax
    return "SYNTAX" condition("O")~code
  end
hs: return condition("C")

haltCallOn: procedure              -- CALL ON HALT around f~call(.nil, o), then a clause
  use arg f, o
  .local~halted = ""
  call on halt name hc
  do
    r = f~call(.nil, o)
    nop
    return .local~halted r
  catch syntax
    return "SYNTAX" condition("O")~code
  end
hc: .local~halted = condition("C"); return

haltCallOnAtCall: procedure        -- CALL ON HALT: what the handler set, read in the next clause
  use arg f, o
  .local~halted = ""
  call on halt name hd
  do
    r = f~call(.nil, o)
    h = .local~halted
    return h r
  catch syntax
    return "SYNTAX" condition("O")~code
  end
hd: .local~halted = condition("C"); return

haltUntrapped: procedure           -- only SYNTAX trapped
  use arg f, o
  do
    r = f~call(.nil, o)
    return "no condition:" r
  catch syntax
    return condition("O")~code
  end

nameError: procedure                -- x[name] and x[name] = 1, name's MAKESTRING raising
  use arg op
  do
    x = .js~Object~new
    if op == "get" then y = x[.BadName~new]
    else x[.BadName~new] = 1
    return "no error"
  catch c = syntax
    return c~code c~additional[1]
  end

errorOf: procedure                  -- f~call(args...): "code message" of its condition
  use arg f, args
  do
    f~sendWith("CALL", args)
    return "no error"
  catch c = syntax
    return c~code c~additional[1]
  end

check: procedure
  parse arg what, ok
  if ok == 1 then do; .local~ok += 1; say "ok  " what; end
  else do; .local~bad += 1; say "FAIL" what; end
  return

::class Thing
::method halts                      -- a HALT in a routine: it does not reach the caller's traps
  call haltsHere
::method add
  use arg n
  return 1 + n
::method mine
  raise syntax 98.900 array("a Rexx error of its own")
::method halt
  raise halt
::method callBack
  use arg f
  return f~call(.nil)
::method propagate
  use arg f
  do
    return f~call(.nil)
  catch syntax
    raise propagate
  end
::method throws                     -- a thrown USER condition
  throw user badConfig description "no port" array (1, 2)
::method throwsSyntax
  throw syntax 40.1 array ("FOO")
::method descr
  raise syntax 98.900 additional ("given") description "my description" return 5
::method user
  raise user mine description "the description" additional ("one", "two") return 7
::method raises                     -- NOTREADY, ERROR (RC 5) or FAILURE (RC 6)
  use arg c
  if c == "NOTREADY" then raise notready description "the description" return 8
  if c == "ERROR" then raise error 5 description "the description" return 9
  raise failure 6 description "the description" return 10
::method binary
  return "ff"x
::method badValue                   -- a value whose conversion for JavaScript raises SYNTAX
  use arg kind
  select
    when kind == "supplier" then return .BadArray~new~~append(1)
    when kind == "supplierdescr" then return .BadArrayDescr~new~~append(1)
    when kind == "dimensions" then return .BadDims~new~~append(1)
    when kind == "makestring" then return .BadString~new("abc")
    when kind == "dirsupplier" then return .BadDir~new~~put(1, "a")
    when kind == "nosupplier" then return .NoSupplier~new~~put(1, "a")
    when kind == "nosupplier2" then return .NoSupplier2~new~~put(1, "a")
    otherwise return .EndlessArray~new~~append(1)
  end

::class Bytes
::method makeString
  return "ab" || "ff"x
::method string
  return "ab" || "ff"x

::class BadArray subclass Array
::method supplier
  raise syntax 93.900 array("from supplier")

::class BadArrayDescr subclass Array
::method supplier
  raise syntax 93.900 array("from supplier") description "supplier's description" return 6

::class BadDims subclass Array
::method dimensions
  raise syntax 93.900 array("from dimensions")

::class BadString subclass String
::method makestring
  raise syntax 93.900 array("from makestring")

::class BadDir subclass Directory
::method supplier
  raise syntax 93.900 array("from dirsupplier")

::class EndlessArray subclass Array  -- a SUPPLIER always AVAILABLE whose NEXT raises
::method supplier
  return .EndlessSupplier~new(.array~of(1), .array~of(1))

::class EndlessSupplier subclass Supplier
::method available
  return 1
::method next
  raise syntax 93.900 array("from next")

::class NoSupplier subclass Directory -- a SUPPLIER that answers a string
::method supplier
  return "zz"

::class NoSupplier2 subclass Directory -- a SUPPLIER that answers nothing
::method supplier
  return

::class BadName                     -- a MAKESTRING that raises
::method makestring
  raise syntax 93.900 array("from name")

::requires "js.cls"

-- the condition that calling f gives, as "condition|rc|description|thrown|additional"
::routine thrownBy
  use arg f
  do
    f~call(.nil)
    return "no condition"
  catch c = any
    add = c~additional
    if add~isA(.Array) then add = "[" || add~makeString("L", ",") || "]"
    return c~condition || "|" || show(c~rc) || "|" || c~description || "|" || c~thrown || "|" || show(add)
  end
::routine thrownCode                  -- the code of the SYNTAX a call raises
  use arg f
  do
    f~call(.nil)
    return "no condition"
  catch c = syntax
    return c~code
  end
::routine show
  use arg x
  if x == .nil then return ".nil"
  return x

::routine twoLevels
  use arg f
  return oneLevel(f)
::routine oneLevel
  use arg f
  return f~call(.nil)

::routine haltsHere
  raise halt description "h"

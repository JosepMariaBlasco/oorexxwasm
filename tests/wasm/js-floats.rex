/* js-floats.rex: the text of a JavaScript number in Rexx, in the realm     */
/* where Rexx runs: the worker's in the browser, Node's under Node.  A      */
/* number arrives with the shortest digits that read back as the same       */
/* double, written as ooRexx writes x + 0 under NUMERIC DIGITS 17: plain    */
/* digits unless the integer part needs more than 17 places or the decimals */
/* more than 34; no ".0"; -0 kept; NaN and the infinities as ooRexx spells  */
/* them, "nan", "+infinity", "-infinity".  .js~num reads every form back.   */
/* A Rexx number that does not fit a JavaScript number is a RangeError.    */
/* Prints one line per check; exits 1 if any fails.                         */
.local~ok = 0; .local~bad = 0
.local~fn = .js~Function~new("args", "body", "return new Function(...args.split(','), body)")
num = F("e", "return Function('return ' + e)()")   -- a JavaScript number from an expression

-- literal, then its text in Rexx; the double nearest 1.2345678901234567e-10
-- has the shortest digits 1.2345678901234568e-10
t = .array~of("1e16", "10000000000000000", "1e17", "1E+17", "1.5e17", "1.5E+17", -
  "1e21", "1E+21", "1e-7", "0.0000001", "1e-20", "0.00000000000000000001", -
  "1e-34", "0.0000000000000000000000000000000001", "1e-35", "1E-35", -
  "1.2345678901234567e-10", "0.00000000012345678901234568", -
  "1.2345678901234567e-20", "1.2345678901234567E-20", -
  "1.7976931348623157e308", "1.7976931348623157E+308", "5e-324", "5E-324", -
  "0.30000000000000004", "0.30000000000000004", "-1.5e-35", "-1.5E-35")
do i = 1 to t~items by 2
  v = num~call(.nil, t[i])
  call check t[i] "arrives as" t[i + 1], v == t[i + 1]
end
call check "an integer float has no .0 (1.0 is 1, 2**53 is 9007199254740992)", -
  num~call(.nil, "1.0") == "1" & num~call(.nil, "2**53") == "9007199254740992"
call check "-0 is kept", num~call(.nil, "-0") == "-0"
call check "NaN, Infinity, -Infinity arrive as nan, +infinity, -infinity", -
  num~call(.nil, "NaN") == "nan" & num~call(.nil, "Infinity") == "+infinity" & -
  num~call(.nil, "-Infinity") == "-infinity"
call check "nan and the infinities are not Rexx numbers", -
  datatype(num~call(.nil, "NaN"), "N") = 0 & datatype(num~call(.nil, "Infinity"), "N") = 0

-- 2000 doubles of every magnitude: the text is ooRexx's own x + 0 on the
-- shortest digits, and it reads back as the same double
x = F("n", "let s = 7; const r = () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648;" -
  "const b = new DataView(new ArrayBuffer(8)); globalThis.floatsProbe = [];" -
  "while (floatsProbe.length < n) { b.setUint32(0, r() * 2**32); b.setUint32(4, r() * 2**32);" -
  " let v = b.getFloat64(0); if (floatsProbe.length % 2) v = Number((r() * 10).toFixed(1 + Math.floor(r() * 17)) + 'e' + (Math.floor(r() * 80) - 45));" -
  " if (Number.isFinite(v) && v !== 0) floatsProbe.push(v); } return n")~call(.nil, 2000)
value = F("i", "return floatsProbe[i]")
digits = F("i", "return floatsProbe[i].toExponential()")
same = F("i, x", "return Object.is(floatsProbe[i], x)")
diff = 0; back = 0
numeric digits 17
do i = 0 to 1999
  v = value~call(.nil, i)
  if v \== digits~call(.nil, i) + 0 then diff += 1
  if \same~call(.nil, i, .js~num(v)) then back += 1
end
numeric digits
call check "2000 doubles: the text is x + 0 under NUMERIC DIGITS 17 (" || diff "different)", diff = 0
call check "2000 doubles: .js~num reads each text back as the same double (" || back "different)", back = 0

is = F("x, y", "return Object.is(x, Number(y))")
call check ".js~num reads -0, nan, +infinity, -infinity back", -
  is~call(.nil, .js~num("-0"), "-0") & is~call(.nil, .js~num("nan"), "NaN") & -
  is~call(.nil, .js~num("+infinity"), "Infinity") & is~call(.nil, .js~num("-infinity"), "-Infinity")
call check ".js~num also reads JavaScript's NaN, Infinity, -Infinity", -
  is~call(.nil, .js~num("NaN"), "NaN") & is~call(.nil, .js~num("Infinity"), "Infinity") & -
  is~call(.nil, .js~num("-Infinity"), "-Infinity")
call check ".js~num: inf is not a number (SYNTAX 98.900)", tonum("inf") == "SYNTAX 98.900"

-- out of range: an error that names the cause, not an infinity or a zero
call check "too large: 1E+999, -1E+999, 1.8E+308 are a RangeError", -
  range("1E+999") == "too large" & range("-1E+999") == "too large" & range("1.8E+308") == "too large"
call check "too small: 1E-999, -1E-999 are a RangeError (not 0, -0)", -
  range("1E-999") == "too small" & range("-1E-999") == "too small"
call check "in range: 5E-324, 1.7976931348623157E+308, 0, -0, 0E+999", -
  is~call(.nil, .js~num("5E-324"), "5e-324") & is~call(.nil, .js~num("1.7976931348623157E+308"), "1.7976931348623157e308") & -
  is~call(.nil, .js~num("0"), "0") & is~call(.nil, .js~num("-0"), "-0") & is~call(.nil, .js~num("0E+999"), "0")
call check ".js~box Double, Float, Number: the same errors", -
  boxed("Double", "1E+999") == "too large" & boxed("Float", "1E-999") == "too small" & boxed("Number", "-1E+999") == "too large"

say .ok "passed," .bad "failed"
exit .bad > 0

tonum: procedure                    -- .js~num(x) sent to JavaScript, or its condition
  do
    x = .fn~call(.nil, "x", "return typeof x")~call(.nil, .js~num(arg(1)))
    return x
  catch syntax
    return "SYNTAX" condition("O")~code
  end

range: procedure                    -- .js~num(x): "too large", "too small", or what else happened
  return boxed("", arg(1))

boxed: procedure                    -- .js~box(type, x), or .js~num(x) if type is ""
  use arg type, x
  do
    if type == "" then v = .js~num(x); else v = .js~box(type, x)
    y = .fn~call(.nil, "x", "return typeof x")~call(.nil, v)
    return "no error"
  catch c = syntax
    if c~code \== "98.900" then return "SYNTAX" c~code
    m = c~additional[1]
    if pos("RangeError:", m) > 0 & pos("(too large)", m) > 0 then return "too large"
    if pos("RangeError:", m) > 0 & pos("(too small:", m) > 0 then return "too small"
    return m
  end

F: procedure                        -- F(params, body): a JavaScript function
  return .fn~call(.nil, arg(1), arg(2))

check: procedure
  parse arg what, ok
  if ok == 1 then do; .local~ok += 1; say "ok  " what; end
  else do; .local~bad += 1; say "FAIL" what; end
  return

::requires "js.cls"

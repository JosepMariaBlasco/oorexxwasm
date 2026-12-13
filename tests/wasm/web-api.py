#/*----------------------------------------------------------------------------*/
#/*                                                                            */
#/* Copyright (c) 2026 Rexx Language Association. All rights reserved.         */
#/*                                                                            */
#/* This program and the accompanying materials are made available under       */
#/* the terms of the Common Public License v1.0 which accompanies this         */
#/* distribution. A copy is also available at the following address:           */
#/* https://www.oorexx.org/license.html                                        */
#/*                                                                            */
#/* Redistribution and use in source and binary forms, with or                 */
#/* without modification, are permitted provided that the following            */
#/* conditions are met:                                                        */
#/*                                                                            */
#/* Redistributions of source code must retain the above copyright             */
#/* notice, this list of conditions and the following disclaimer.              */
#/* Redistributions in binary form must reproduce the above copyright          */
#/* notice, this list of conditions and the following disclaimer in            */
#/* the documentation and/or other materials provided with the distribution.   */
#/*                                                                            */
#/* Neither the name of Rexx Language Association nor the names                */
#/* of its contributors may be used to endorse or promote products             */
#/* derived from this software without specific prior written permission.      */
#/*                                                                            */
#/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
#/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
#/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
#/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
#/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
#/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
#/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
#/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
#/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
#/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
#/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
#/*                                                                            */
#/*----------------------------------------------------------------------------*/
"""Assertions over the browser API of the browser runtime (the target rexx_web).

Usage: python3 tests/wasm/web-api.py BIN_WEB
  BIN_WEB: bin-web, the output of the target rexx_web
Serves BIN_WEB (plus tests/wasm/web-api.html, copied into it) with COOP/COEP
on 127.0.0.1:8001 and runs the cases in headless Chromium.  Needs Python
Playwright with Chromium.  Exit status 1 on any failure.
"""
import json, os, re, shutil, subprocess, sys, time
from playwright.sync_api import sync_playwright

if len(sys.argv) != 2:
    sys.exit("usage: web-api.py BIN_WEB")
BIN = sys.argv[1]
HERE = os.path.dirname(os.path.abspath(__file__))
# the patched ooRexx tree (its samples): $OOREXX, default $ORX_WASM_WORK/oorexx
SRC = os.environ.get("OOREXX") or os.path.join(os.environ.get("ORX_WASM_WORK") or os.path.dirname(os.path.dirname(os.path.dirname(HERE))), "oorexx")
for f in ("web-api.html", "web-scripts.html", "web-scripts.rex"):
    shutil.copy(f"{HERE}/{f}", BIN)
# a stand-in debugger for ?rexx-debug=1 (the hook in ooRexx.js)
shutil.copy(f"{HERE}/web-debugger.js", f"{BIN}/ooRexx-debugger.js")
srv = subprocess.Popen([sys.executable, "-c", f"""
import os, sys
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
os.chdir({BIN!r})
class H(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cross-Origin-Opener-Policy','same-origin')
        self.send_header('Cross-Origin-Embedder-Policy','require-corp')
        self.send_header('Cache-Control','no-store')
        super().end_headers()
    def log_message(self, *a): pass
ThreadingHTTPServer(('127.0.0.1',8001),H).serve_forever()
"""])
import atexit; atexit.register(srv.terminate)
# ADDRESS FETCH's test server (another origin: CORS as on the web)
fsrv = subprocess.Popen([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "fetch-server.py"), "8124"])
atexit.register(fsrv.terminate)
time.sleep(0.7)

CASES = [
  ("say", 'say "hello"', {}, lambda r: r["out"] == "hello\n" and r["rc"] == 0),
  # what runs the interpreter (the image comes from a build under Node)
  ("platform name", 'parse source name .; say name .RexxInfo~platform', {},
   lambda r: r["out"] == "BROWSER BROWSER\n" and r["rc"] == 0),
  # SysVersion() is BROWSER; wasmsystem.cls names the engine, and gives no
  # version of it or of the browser
  ("wasm system", 'say SysVersion(); w = .WasmSystem; say w~toolchain w~target; '
     'say "["w~runtime"]["w~runtimeVersion"]"; say w~host"["w~hostVersion"]"; ::requires "wasmsystem.cls"', {},
   lambda r: r["rc"] == 0 and r["out"] == "BROWSER\nEmscripten wasm32-emscripten\n[%s][]\nBROWSER[]\n" %
     {"chromium": "V8", "firefox": "SpiderMonkey", "webkit": "JavaScriptCore"}[os.environ.get("ENGINE", "chromium")]),
  ("rc", 'exit 3', {}, lambda r: r["rc"] == 3),
  ("utf8", 'say "añø€"', {}, lambda r: r["out"] == "añø€\n"),
  ("stderr", 'call lineout "STDERR", "oops"', {}, lambda r: r["err"] == "oops\n"),
  ("syntax error", 'say 1 +', {}, lambda r: "Error 35" in r["err"] and r["rc"] != 0),
  ("fixed stdin", 'do while lines() > 0; parse pull l; say "<"l">"; end',
     {"stdin": "a\nb\nc\n"}, lambda r: r["out"] == "<a>\n<b>\n<c>\n"),
  ("interactive pull", 'call charout , "Name? "; parse pull n; say "Hi" n"!"; pull x; say "x=" x',
     {"inputs": ["Ana", "two"]}, lambda r: r["out"] == "Name? Hi Ana!\nx= TWO\n" and r["asks"] == 2),
  ("eof", 'l = linein(); say "eof=" lines() "["l"]"; say "done"', {"inputs": []},
     lambda r: r["out"].endswith("done\n") and r["asks"] >= 1),
  # transient stream: CHARS() is 1 while data is waiting (as native ooRexx)
  ("chars()", 'say chars(); parse pull .; say chars()', {"stdin": "abc\n"}, lambda r: r["out"] == "1\n0\n"),
  ("stop loop", 'do forever; nop; end', {"stopAfterMs": 1500},
     lambda r: r["stopped"] and r["rc"] is None),
  ("start threads", 'do i = 1 to 3; o = .x~new; o~start("go", i); end; call syssleep 0.5\n'
                    '::class x; ::method go; use arg i; say "t" i',
     {}, lambda r: sorted(r["out"].split("\n")[:3]) == ["t 1", "t 2", "t 3"]),
  ("files out", 'call lineout "out.txt", "data"; call lineout "out.txt"', {},
     lambda r: r["files"].get("/home/rexx/out.txt") == "data\n"),
  ("files in", 'say linein("in.txt")', {"files": {"/home/rexx/in.txt": "from page\n"}},
     lambda r: r["out"] == "from page\n"),
  ("requires json", 'j = .json~new; say j~toJSON(.array~of(1,2))\n::requires "json.cls"', {},
     lambda r: "[1,2]" in r["out"].replace(" ", "")),
  ("requires rxregexp", 'm = .RegularExpression~new("a+b"); say m~match("aaab")\n::requires "rxregexp.cls"',
     {}, lambda r: r["out"] == "1\n"),
  # command environments written in JavaScript (.JSCommandHandler), in the worker's realm: the portable test
  ("js commands", open(f"{HERE}/js-commands.rex").read(), {"js": {"worker": True}},
     lambda r: "74 passed, 0 failed" in r["out"] and "FAIL " not in r["out"] and r["rc"] == 0),
  # ... and a function of the page: its ctx calls give Promises
  ("js commands page", 'f = .js~page~Function~new("c", "ctx", "return ctx.getVar(\'X\').then((x) => \' \' + c + \' \' + x * 2)")\n'
                       '.CommandHandler~register("P", .JSCommandHandler~new(f)); x = 21; address p "go"; say "["rc"]"\n'
                       'g = .js~page~Function~new("c", "ctx", "return ctx.hasVar(\'X\').then((b) => b === true ? 1 : 0)")\n'
                       '.CommandHandler~register("P", .JSCommandHandler~new(g)); address p "go"; say rc\n'
                       'h = .js~page~Function~new("c", "ctx", "throw new TypeError(\'in the page\')")\n'
                       '.CommandHandler~register("P", .JSCommandHandler~new(h)); do; address p "go"\n'
                       'catch c = syntax; say c~code c~additional[2]~message; end\n'
                       'k = .js~page~Function~new("c", "ctx", "return ctx.getVar(\'1abc\')")\n'
                       '.CommandHandler~register("P", .JSCommandHandler~new(k)); do; address p "go"\n'
                       'catch c = syntax; say c~code (c~message~pos("1abc") > 0); end\n'
                       'e = .js~page~Function~new("c", "ctx", "return ctx.raiseError(5)")\n'
                       '.CommandHandler~register("P", .JSCommandHandler~new(e)); call on error name e1; address p "go"; call off error\n'
                       'n = .js~page~Function~new("c", "ctx", "return -3")\n'
                       '.CommandHandler~register("P", .JSCommandHandler~new(n)); address p "go"; say "negative" rc\n'
                       'exit\n'
                       'e1: say condition("C") rc; return\n'
                       '::requires "js.cls"', {"js": {"page": True}},
     lambda r: r["out"] == "[ go 42]\n1\n98.900 in the page\n93.985 1\nERROR 5\nnegative -3\n"),
  ("rexxtry", 'call "/home/rexx/rexxtry.rex"',
     {"files": {"/home/rexx/rexxtry.rex": open(f"{SRC}/samples/rexxtry.rex").read()},
      "inputs": ["say 6*7", "x = 'abc'; say reverse(x)", "exit"]},
     lambda r: "42\n" in r["out"] and "cba\n" in r["out"] and r["asks"] == 3),
  ("args", 'parse arg a; say "["a"]"', {"args": ["x", "y"]}, lambda r: r["out"] == "[x y]\n"),
  ("trace ?", 'trace ?r; a = 1; b = 2; say a + b', {"inputs": ["", "", "", ""]},
     lambda r: r["out"].endswith("3\n") and r["asks"] >= 2),
  # what the interpreter writes is marked: trace lines, error messages
  ("trace marked", 'call lineout "STDERR", "plain"; trace r; a = 1 + 2; trace off', {},
     lambda r: "*-* a = 1 + 2" in r["trace"] and ">>>" in r["trace"] and "plain" not in r["trace"]
               and "plain\n" in r["err"] and r["errmsg"] == ""),
  ("error marked", 'x = 1\ncall nosuchroutine', {},
     lambda r: "Error 43 running" in r["errmsg"] and "Error 43.1:" in r["errmsg"]
               and "*-* call nosuchroutine" in r["trace"] and "Error" not in r["trace"]),
  ("trace to stdout", '.traceOutput~destination(.output); trace r; a = 1', {},
     lambda r: "*-* a = 1" in r["out"] and "*-* a = 1" in r["trace"] and r["err"] == ""),
  # interactive trace reads .debugInput, PULL reads .input: each request says which
  # prefixes (as BSF4ooRexx's for Rexx run from another language)
  ("prefixes", 'say "a"; call charout , "b"; say "c"; .error~lineout("e"); trace r; x = 1',
     {"prefixes": True},
     lambda r: r["out"] == "REXXout>a\nREXXout>bc\n" and r["err"].startswith("REXXerr>e\nREXXtrc>")
               and all(l.startswith("REXXtrc>") for l in r["err"].splitlines()[1:])),
  ("prefixes: input prompt", 'call charout , "Name? "; parse pull n; say "Hi" n', {"prefixes": True, "inputs": ["Ana"]},
     lambda r: r["out"] == "REXXout>Name? REXXin?>REXXout>Hi Ana\n"),
  ("prefixes: own strings", 'say "a"; say "b"', {"prefixes": {"out": "R> "}},
     lambda r: r["out"] == "R> a\nR> b\n"),
  ("prefixes: off by default with onOut", 'say "a"', {}, lambda r: r["out"] == "a\n"),
  ("console: lines, prefixed", 'say "a"; say "b"; .error~lineout("e"); call charout , "tail"', {"console": True},
     lambda r: r["out"] == "REXXout>a\nREXXout>b\nREXXout>tail\n" and r["err"] == "REXXerr>e\n"),
  ("console: prefixes false", 'say "a"', {"console": True, "prefixes": False}, lambda r: r["out"] == "a\n"),
  ("debug input", 'trace ?r; a = 1; pull x; say "x=[" || x || "]"', {"inputs": [""] * 8},
     lambda r: "x=[]" in r["out"] and True in r["debug"] and False in r["debug"]),
  # the marks are per thread: several threads tracing and writing at once
  ("marks per thread", '.traceObject~option = "s"; c = .c~new\n'
                       'do i = 1 to 4; .w~new~start("run", i, c); end; c~wait(4); say "total" c~n\n'
                       '::class w; ::method run; use arg n, c\n'
                       '  do step = 1 to 3; call SysSleep 0.01 * n; say "  worker" n "step" step; end; c~add\n'
                       '::class c; ::attribute n get; ::method init; expose n; n = 0\n'
                       '::method add; expose n; n += 1\n'
                       '::method wait; expose n; use arg k; guard on when n >= k\n'
                       '::options trace r', {},
     lambda r: r["out"].count("  worker") == 12 and "total 4\n" in r["out"] and "*-*" in r["err"]
               and r["err"] == r["trace"] and r["errmsg"] == ""),
  # JDOR: the drawing command handler (wasm/web-jdor.*, wasm/web/jdor.cls)
  ("jdor draw", 'address jdor\nnewImage 100 80; color red; moveTo 10 10; fillRect 30 30\n'
                'winTitle "T1"; winShow; sleep 0.2\n::requires "jdor.cls"',
     {"probe": [20, 20]}, lambda r: r["rc"] == 0 and r["jdor"] and list(r["jdor"].values())[0]["title"] == "T1"
                                   and list(r["jdor"].values())[0]["frames"] >= 1
                                   and list(r["jdor"].values())[0]["probe"] == [255, 0, 0, 255]),
  # an unexpected exception (not one the Java handler throws): SYNTAX 98.900,
  # with the TypeError and its stack; a JdorError is still ERROR -102
  ("jdor unexpected", 'w = .js; saved = w~js.getStrict("OffscreenCanvas")\n'
                      'w~js.setStrict("OffscreenCanvas", w~Function~new("throw new TypeError(\'no canvas\')"))\n'
                      'do; address jdor "newImage 20 20"\n'
                      'catch c = syntax; end; a = c~additional\n'
                      'say c~code a~items a[1] "|" a[2]~js.className a[2]~message "|" (a[3]~length > 0)\n'
                      'w~js.setStrict("OffscreenCanvas", w~Function~new("throw \'x\'"))\n'
                      'do; address jdor "newImage 20 20"\n'
                      'catch c = syntax; a = c~additional; say c~code a~items a[1] "|" a[2]; end\n'
                      'w~js.setStrict("OffscreenCanvas", w~Function~new("throw null"))\n'
                      'do; address jdor "newImage 20 20"\n'
                      'catch c = syntax; a = c~additional; say c~code a~items a[1] "|" a[2]; end\n'
                      'w~js.setStrict("OffscreenCanvas", saved)\n'
                      'call on error name e1; address jdor "fillRect X 1"; say "no error"; exit\n'
                      'e1: say condition("C") rc\n'
                      '::requires "jdor.cls"\n::requires "js.cls"', {"js": {"worker": True}},
     lambda r: r["out"] == "98.900 3 JavaScript error: TypeError: no canvas | TypeError no canvas | 1\n98.900 2 JavaScript error: x | x\n"
                           "98.900 2 JavaScript error: null | The NIL object\nERROR -102\n"),
  ("jdor results", 'address jdor\nmoveTo 3 4; moveTo 5 6; say rc\ncolor c1 1 2 3; color; '
                   'say rc~toString rc~red rc~getBlue\nstringBounds "Rexx"; say words(rc)\ntranslate; say rc\n'
                   '::requires "jdor.cls"', {},
     lambda r: re.fullmatch(r"3 4\nJDOR Color #\d+: r=1,g=2,b=3,a=255 1 3\n4\n0\.0 0\.0\n", r["out"]) is not None),
  # the objects say what they are (no Java): STRING, TOSTRING, KIND; errors "JDOR (web): ..."
  ("jdor identity", 'address jdor\nnewImage 50 40; image; say rc; say rc~toString; say rc~kind rc~width\n'
                    'font f "Serif bold 20"; font; say rc~kind; say rc~string~left(15)\n'
                    'do; fillRect x 1\ncatch error; say rc condition("A")[1]; end\n::requires "jdor.cls"', {},
     lambda r: re.fullmatch(r"a JDOR Image \(#\d+\)\nJDOR Image #\d+: 50x40, type 2 \(ARGB\), an OffscreenCanvas\n"
                            r"Image 50\nFont\na JDOR Font \(#\d*\n-102 ERROR +-102 command # +\d+ \[FILLRECT X 1\].* cause: \[JDOR \(web\): not a number: \"X\"\]\n", r["out"]) is not None
               and "java" not in r["out"].lower()),
  ("jdor conditions", 'address jdor\nnoSuchCommand; say .rs rc\nfillRect x y; say .rs rc\n'
                      'do; color unknownColor; say "not here"\ncatch error; say "ERROR" rc condition("D"); end\n'
                      '::requires "jdor.cls"', {},
     lambda r: "-1 -1\n" in r["out"] and "1 -102\n" in r["out"] and "ERROR -3 COLOR UNKNOWNCOLOR" in r["out"]
               and "not here" not in r["out"]),
  ("jdor redirection", 'o = .array~new\naddress jdor with output append using (o)\n'
                       'moveTo 10.4 20; "-- note"; color blue\naddress jdor with input using ("newImage 10 10", "moveTo 1 2")\n'
                       '"-- go"; address jdor; moveTo; say rc; say o~makeString("L", "|")\n::requires "jdor.cls"', {},
     lambda r: r["out"] == "1 2\nmoveTo 10 20|-- note|color BLUE\n"),
  ("jdor bsf compat", 'h = .bsf~new("org.oorexx.handlers.jdor.JavaDrawingHandler"); call BsfCommandHandler "add", "X", h\n'
                      'xs = bsf.createJavaArrayOf("int.class", 0, 50, 0); ys = bsf.createJavaArrayOf("int.class", 0, 0, 50)\n'
                      'address x\nnewImage 60 60; shape tri polygon "xs" "ys" 3; shapeBounds tri; say pp(rc)\n'
                      'say .java.lang.System~getProperty("user.home")\n::requires "BSF.CLS"', {},
     lambda r: r["out"] == "[0.0 0.0 50.0 50.0]\n/home/rexx\n"),
  ("jdor images", 'address jdor\nnewImage 40 30; fillRect 40 30; saveImage pic.png\n'
                  'call addJdorHandler "B"; address b\nloadImage p pic.png; say rc; image; img = rc\n'
                  'address jdor\nnewImage 50 50; moveTo 5 5; drawImage "img"; imageSize; say rc\n::requires "jdor.cls"', {},
     lambda r: r["out"] == "40 30\n50 50\n" and r["files"].get("/home/rexx/PIC.PNG", "").startswith("PNG")),
  ("jdor areas", 'address jdor\nshape a rect 0 0 10 10; shape b rect 5 0 10 10\n'
                 'shape u area a; areaAdd u b; shapeBounds u; say rc\nshape i area a; areaIntersect i b; shapeBounds i; say rc\n'
                 '::requires "jdor.cls"', {},
     lambda r: r["out"] == "0.0 0.0 15.0 10.0\n5.0 0.0 5.0 10.0\n"),
  # methods that read the object now (JdorObjectCall): an Image's getRGB(x, y) is its current pixel
  ("jdor getRGB", 'address jdor\nnewImage 20 20; image; img = rc; say img~getRGB(5, 5)\n'
                  'color red; fillRect 10 10; say img~getRGB(5, 5) img~getRGB(15, 15)\n'
                  'pushImage snap; imageCopy snap; cp = rc; color blue; fillRect 10 10; say cp~getRGB(5, 5) img~getRGB(5, 5)\n'
                  'color half 0 255 0 128; fillRect 20 20; p = img~getRGB(15, 15); numeric digits 12; p = p + 2**32\n'
                  'say p % 2**24 (p % 256 // 256 >= 254); numeric digits\n'
                  'newImage 4 4 TYPE_INT_RGB; image; say rc~getRGB(0, 0)\n'
                  'do; say img~getRGB(20, 0)\ncatch c = syntax; say c~code c~message; end\n'
                  '::requires "jdor.cls"', {},
     lambda r: r["out"] == "0\n-65536 0\n-65536 -16776961\n128 1\n-16777216\n93.900 JDOR (web): Coordinate out of bounds!.\n"),
  ("jdor getters", 'address jdor\nnewImage 20 20\n\'stroke s 2 0 0 10 "(4,2)" 1\'; stroke; da = rc~getDashArray; say da~items da[1] da[2]\n'
                   'stroke t 1; stroke; say rc~getDashArray\n'
                   'shape r rect 10 10 20 20; shape a area r; say rc~isRectangular rc~isEmpty\n'
                   'shape e ellipse 0 0 10 10; shape b area e; say rc~isRectangular; areaSubtract a r; say rc~isEmpty\n'
                   '\'shape pg Polygon "(10,40,10)" "(10,10,40)" 3\'; say rc~npoints\n'
                   'pathIterator r; say rc~isDone rc~getWindingRule\n'
                   'do; say rc~noSuchMethod(1)\ncatch c = syntax; say c~code; end\n::requires "jdor.cls"', {},
     lambda r: r["out"] == "2 4.0 2.0\nThe NIL object\n1 0\n0\n1\n3\n0 1\n97.1\n"),
  # render aliasOff: a pixel is painted or not, as Java without antialiasing
  ("jdor aliasOff", 'address jdor\nnewImage 40 40; render aliasOff; color red\nmoveTo 3 3; fillOval 30 25; moveTo 2 36; drawLine 37 36\n'
                    'image; img = rc; bad = 0; ink = 0\n'
                    'do y = 0 to 39; do x = 0 to 39; p = img~getRGB(x, y); if p = -65536 then ink += 1; else if p \\= 0 then bad += 1; end; end\n'
                    'say bad (ink > 500) img~getRGB(20, 36) img~getRGB(20, 37)\n'
                    'newImage 40 40; render aliasOff; color red; shape a arc 5 5 30 30 0 90 pie; drawShape a\n'
                    'image; say rc~getRGB(28, 20) rc~getRGB(28, 21) rc~getRGB(20, 12) rc~getRGB(21, 12)\n'
                    'newImage 40 40; render aliasOn; color red; moveTo 3 3; fillOval 30 25; image; img = rc; bad = 0\n'
                    'do y = 0 to 39; do x = 0 to 39; p = img~getRGB(x, y); if p \\= 0, p \\= -65536 then bad += 1; end; end\n'
                    'say (bad > 0)\n::requires "jdor.cls"', {},
     lambda r: r["out"] == "0 1 -65536 0\n-65536 0 -65536 0\n1\n"),
  ("jdor argument errors", 'address jdor\n\'newImage -5 10\'; say rc\n\'shape s polygon "(1,2)" "(1,2,3)" 3\'; say rc\n'
                           'e = .array~new; address jdor with error append using (e); pathWindingRule; say rc\n'
                           'say e[1]~substr(e[1]~pos("cause: [") + 8)\n::requires "jdor.cls"', {},
     lambda r: r["out"] == "-102\n-102\n-102\nJDOR (web): this command needs exactly 1 or 2 arguments (the name of the shape and "
                           "optionally the new winding rule argument), received 0 instead]\n"),
  # as the Java handler with the corrections of October 2026: arc x y width height, clip and
  # pathWindingRule return the previous value, only RESET resets a transform, an unknown
  # font is -13, a failing saveImage -16, shapeBounds takes a Rexx variable
  ("jdor corrections", 'trace off; address jdor\nnewImage 40 40\nshape a arc 0 0 50 100 0 360 open; shapeBounds a; say rc\n'
                       'clip 10 10 20 20; say (rc == .nil); clip 20 20 20 20; say rc\n'
                       'shape p path; pathWindingRule p 0; say rc; pathWindingRule p 1; say rc\n'
                       '\'transform r\'; say rc; \'font f NoSuchFontAtAll\'; say rc; \'saveImage /nonexistent/dir/x.png\'; say rc\n'
                       '\'shape r rect 1 2 3 4\'; sh = rc; \'shapeBounds sh\'; say rc\n::requires "jdor.cls"', {},
     lambda r: r["out"] == "0.0 0.0 50.0 100.0\n1\n10 10 20 20\n1\n0\n-102\n-13\n-16\n1.0 2.0 3.0 4.0\n"),
  # bindings stack, as .CommandHandler~register: over a handler written in Rexx,
  # over each other; ~deregister uncovers what was below, a handler on top of
  # them included
  ("jdor stacked", '.CommandHandler~register("PAD", .Mine~new)\n'
                   'h1 = newJdorHandler(); h2 = newJdorHandler()\n'
                   'call bindJdorHandler "PAD", h1; address pad "newImage 100 100"\n'
                   'call bindJdorHandler "PAD", h2; address pad "newImage 30 40"\n'
                   'address pad "imageSize"; say rc .CommandHandler~handlers("PAD")~items\n'
                   'x = .CommandHandler~deregister("PAD"); address pad "imageSize"; say rc\n'
                   '.CommandHandler~register("PAD", .Mine~new); address pad "x"; say rc\n'
                   'x = .CommandHandler~deregister("PAD"); address pad "imageSize"; say rc\n'
                   'x = .CommandHandler~deregister("PAD"); address pad "x"; say rc\n'
                   'x = .CommandHandler~deregister("PAD"); do; address pad "x"; exit\n'
                   'catch failure; say "FAILURE" rc; end\n'
                   '::requires "jdor.cls"\n::class Mine subclass CommandHandler\n::method command\n  return "mine"', {},
     lambda r: r["out"] == "30 40 3\n100 100\nmine\n100 100\nmine\nFAILURE 30\n"),
  # ADDRESS FETCH (wasm/web/fetch.cls over .CommandHandler and js.cls): the portable test
  ("fetch", open(f"{HERE}/fetch.rex").read(), {"js": {"worker": True}, "args": ["http://127.0.0.1:8124"]},
     lambda r: "45 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # ADDRESS DOM (wasm/web/dom.cls over .CommandHandler and js.cls): the portable test
  ("dom", open(f"{HERE}/dom.rex").read(), {"js": {"page": True}, "dom": {"root": None}},
     lambda r: "76 passed, 0 failed" in r["out"] and r["rc"] == 0),
  ("dom no page", 'call on failure name f; address dom "TEXT x"; say rc; exit; f: return\n::requires "dom.cls"', {},
     lambda r: r["out"] == "-1\n" and "js: {page: true}" in r["err"]),
  ("dom default root", 'address dom "CREATE x span hi INTO s"; say s~parentElement~tagName; address dom "x REMOVE"\n'
                       '::requires "dom.cls"', {"js": {"page": True}},
     lambda r: r["out"] == "BODY\n"),
  ("dom root option", 'address dom "CREATE x span hi INTO s"; say s~parentElement~id; address dom "x REMOVE"\n'
                      '::requires "dom.cls"', {"js": {"page": True}, "dom": {"root": "#log"}},
     lambda r: r["out"] == "log\n"),
  # .JSObject: JavaScript objects as Rexx objects (wasm/web-js.cpp, wasm/js-bridge.js, wasm/web/js.cls)
  ("js not granted", 'say .js~Math~max(1, 2)\n::requires "js.cls"', {},
     lambda r: "did not grant the worker realm" in r["errmsg"] and r["rc"] != 0),
  ("js core", 'say .js .js~Math~max(3, 7) .js~math~MAX(1, 2)\nm = .js~Map~new; m~set("a", 1); say m~size m~get("a") m~has("b")\n'
              'o = .js~newObject(.directory~of(("x", 1))); o["y"] = .js~num(2); say .js~JSON~stringify(o)\n'
              'a = .js~JSON~parse("[10,20]"); say a~length a[1] a~js.className; do x over a; say x; end\n'
              'say (.js~Math == .js~Math) (.js~Math == .js~JSON) (o~nothing == .js~undefined) .js~eval("0.1+0.2") .js~eval("true")\n'
              'say (o~nothing == .nil) (.js~JSON~parse("null") == .nil) o~js.hasProperty("x") o~js.hasProperty("nothing") .js~undefined (.js~eval("undefined") == .js~undefined)\n'
              '::requires "js.cls"', {"js": {"worker": True}},
     lambda r: r["out"] == "a JSObject (global, worker) 7 2\n1 1 0\n{\"x\":\"1\",\"y\":2}\n2 10 Array\n10\n20\n"
                           "1 0 1 0.30000000000000004 1\n0 1 1 0 undefined 1\n" and r["rc"] == 0),
  ("js await", 'say .js~fetch("web-api.html")~await~text~await~pos("rexxRun") > 0\n'
               'say .js~eval("new Promise(r => setTimeout(() => r(42), 50))")~await\n'
               'do; .js~Promise~reject(.js~Error~new("boom"))~await\n'
               'catch c = syntax; say c~message; say c~additional[2]~message; end\n'
               '::requires "js.cls"', {"js": {"worker": True}},
     lambda r: r["out"] == "1\n42\nJavaScript error: Error: boom.\nboom\n"),
  ("js errors", 'do; .js~JSON~parse("{"); catch c = syntax; say c~code; end\n'
                'do; .js~Math~nothing(1); catch c = syntax; say c~message; end\n'
                'do; say .js~page; catch c = syntax; say c~message; end\n'
                'say .js~require("x")\n::requires "js.cls"', {"js": {"worker": True}},
     lambda r: r["out"].startswith("98.900\nJavaScript error: TypeError: a Math has no method NOTHING.\n"
                                   "JavaScript error: Error: JavaScript is not available: the page running ooRexx did not grant the page realm (ooRexx run option js: {page: true}).\n")
               and "only available under Node" in r["errmsg"] and "line 4" in r["errmsg"]),
  ("js threads, release", 'do i = 1 to 3000; o = .js~newObject; end; say o~string~word(4) < 3000\n'
                          'do t = 1 to 4; .w~new~start("go", t); end; call syssleep 0.6\n'
                          '::class w; ::method go; use arg t; p = .js~eval("new Promise(r => setTimeout(() => r(" t "), 100))"); say "t" p~await\n'
                          '::requires "js.cls"', {"js": {"worker": True}},
     lambda r: r["out"].split("\n")[0] == "1" and sorted(r["out"].split("\n")[1:5]) == ["t 1", "t 2", "t 3", "t 4"]),
  # the page realm: the DOM of the page that runs ooRexx (.js~page)
  ("js page", 'w = .js~page; say w; doc = w~document\n'
              'p = doc~createElement("p"); p~id = "fromRexx"; p["textContent"] = "Hola desde Rexx"; doc~body~appendChild(p)\n'
              'q = doc~getElementById("fromRexx"); say q~js.className (q == p) q~textContent q~tagName\n'
              'say w~eval("new Promise(r => setTimeout(() => r(document.getElementById(\'fromRexx\').textContent.length), 30))")~await\n'
              'do i = 1 to 2000; e = doc~createElement("span"); end; say e~string~word(4) < 2000\n'
              'p~remove; say doc~getElementById("fromRexx") == .nil\n'
              '::requires "js.cls"', {"js": {"page": True}},
     lambda r: r["out"] == "a JSObject (Window #0, page)\nHTMLParagraphElement 1 Hola desde Rexx P\n15\n1\n1\n" and r["rc"] == 0),
  ("js page not granted", 'say .js~page\n::requires "js.cls"', {"js": {"worker": True}},
     lambda r: "did not grant the page realm" in r["errmsg"] and r["rc"] != 0),
  ("js realms apart", 'doc = .js~page~document; do\n'
                      'doc~body~appendChild(.js~newObject)\n'
                      'catch c = syntax; say c~message; end\n::requires "js.cls"', {"js": {"worker": True, "page": True}},
     lambda r: 'cannot be used in realm "page"' in r["out"]),
  # events: .js~handler, .js~nextEvent, .js~runEventLoop
  ("js events worker", 'c = .counter~new; h = .js~handler(c, "tick", "preventDefault queued")\n'
                       'say h; t = .js~setInterval(h, 10, "x"); .js~runEventLoop; .js~clearInterval(t); h~release\n'
                       'say c~n .js~nextEvent(0) .js~nextEvent(0.2)\n'
                       '::class counter; ::attribute n; ::method init; expose n; n = 0\n'
                       '::method tick; expose n; use arg a; n += 1; if n = 3 then .js~stopEventLoop; say "tick" n a\n'
                       '::requires "js.cls"', {"js": {"worker": True}},
     lambda r: r["out"] == "a JSHandler (a COUNTER~TICK)\ntick 1 x\ntick 2 x\ntick 3 x\n3 The NIL object The NIL object\n"),
  # synchronous handlers (the default in the worker's realm): a comparator, map,
  # a condition as RexxError, no waiting for JavaScript meanwhile, a timer's
  # call run on its own thread (which may wait); the page: always queued
  ("js handlers sync", 'a = .js~newArray(.js~num(3), .js~num(1), .js~num(2)); a~sort(.js~handler(.o~new, "cmp"))\n'
                       'say a~join(",") .js~newArray(.js~num(1), .js~num(2))~map(.js~handler(.o~new, "twice"))~join(",")\n'
                       'do; .js~newArray(1)~forEach(.js~handler(.o~new, "bad"))\n'
                       'catch c = syntax; say (c~code == "41.1"); end\n'
                       'do; .js~newArray(1)~forEach(.js~handler(.o~new, "waits"))\n'
                       'catch c = syntax; say (c~message~pos("cannot wait for a Promise") > 0); end\n'
                       'o = .o~new; .js~setTimeout(.js~handler(o, "later"), 1); do 50 while o~got == ""; call SysSleep 0.02; end; say o~got\n'
                       'b = .js~page~Array~of(.js~num(3), .js~num(1)); b~sort(.js~handler(.o~new, "cmp")); say b~join(",") (.js~nextEvent(1) \\== .nil)\n'
                       '::class o; ::attribute got; ::method init; expose got; got = ""\n'
                       '::method cmp; use arg x, y; return .js~num(x - y)\n'
                       '::method twice; use arg v; return .js~num(v * 2)\n'
                       '::method bad; return 1 + "a"\n'
                       '::method waits; return .js~Promise~resolve(1)~await\n'
                       '::method later; expose got; got = "later" .js~Promise~resolve("ok")~await\n'
                       '::requires "js.cls"', {"js": {"worker": True, "page": True}},
     lambda r: r["out"] == "1,2,3 2,4\n1\n1\nlater ok\n3,1 1\n"),
  # Rexx classes extending JavaScript classes (.js~extend), in the worker's realm: the portable test
  ("js extend", open(f"{HERE}/js-extend.rex").read(), {"js": {"worker": True}},
     lambda r: "31 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # Rexx objects in JavaScript (RexxProxy), in the worker's realm: the portable test
  ("js proxy", open(f"{HERE}/js-proxy.rex").read(), {"js": {"worker": True}},
     lambda r: "29 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # a USER condition in Rexx code the page calls, trapped by SIGNAL ON in the
  # code that waits for the page: the page is answered, and goes on
  ("js page signal", 'f = .js~page~Function~new("o", "return o.user().then(() => \'resolved\', (e) => \'told\')")\n'
                     'signal on user mine name got; r = f~call(.nil, .Thing~new)~await; say "no trap" r; exit\n'
                     'got: say "trapped" condition("D"); say .js~page~Math~max(1, 2)\n'
                     '::class Thing\n::method user\n  raise user mine description "the description" return 7\n'
                     '::requires "js.cls"', {"js": {"page": True}},
     lambda r: r["out"] == "trapped the description\n2\n" and r["rc"] == 0),
  # errors both ways and text, in the worker's realm: the portable test
  ("js errors", open(f"{HERE}/js-errors.rex").read(), {"js": {"worker": True}},
     lambda r: "103 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # booleans both ways (.LogicalWrapper), in the worker's realm: the portable test
  ("js booleans", open(f"{HERE}/js-booleans.rex").read(), {"js": {"worker": True}},
     lambda r: "25 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # the shape of an Array (sparse, multi-dimensional, cycles), in the worker's realm
  ("js arrays", open(f"{HERE}/js-arrays.rex").read(), {"js": {"worker": True}},
     lambda r: "36 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # the text of a number (float text), in the worker's realm
  ("js floats", open(f"{HERE}/js-floats.rex").read(), {"js": {"worker": True}},
     lambda r: "27 passed, 0 failed" in r["out"] and r["rc"] == 0),
  # in the page: its string for the DOM; a call is queued and gives a Promise:
  # run by a thread waiting for JavaScript (here, the one in ~await) or by
  # the one taking events; a condition rejects it with a RexxError
  ("js proxy page", 'el = .js~page~document~createElement("p"); el~textContent = .thing~new\n'
                    'say el~textContent\n'
                    'f = .js~page~Function~new("o", "return o.ping(41).then((v) => \'resolved \' + v, (e) => e.message)")\n'
                    'say f~call(.nil, .thing~new)~await\n'
                    'g = .js~page~Function~new("o", "return o.bad().then(() => \'no\', (e) => e.name + \' \' + e.message)")\n'
                    'say g~call(.nil, .thing~new)~await\n'
                    '::requires "js.cls"\n::class thing\n::method string; return "a thing"\n'
                    '::method ping; use arg n; return n + 1\n::method bad; return 1 + "a"',
     {"js": {"worker": True, "page": True}},
     lambda r: r["out"].startswith("a thing\nresolved 42\nRexxError Error 41.1") and r["rc"] == 0),
  ("js page calls queued", 'h = .host~new; f = .js~page~Function~new("o", "setTimeout(() => o.hit(5).then((v) => o.done(v)), 20)")\n'
                           'f~call(.nil, h); .js~runEventLoop; say "after" h~got\n'
                           '::requires "js.cls"\n::class host\n::attribute got\n'
                           '::method hit; use arg n; say "hit" n; return n * 2\n'
                           '::method done; expose got; use arg got; say "done" got; .js~stopEventLoop',
     {"js": {"page": True}},
     lambda r: r["out"] == "hit 5\ndone 10\nafter 10\n" and r["rc"] == 0),
  ("js extend page", 'do; .js~extend(.el, .js~page~HTMLElement)\n'
                     'catch c = syntax; say (c~message~pos("where JavaScript can wait for Rexx") > 0); end\n'
                     '::requires "js.cls"\n::class el subclass JSObject', {"js": {"worker": True, "page": True}},
     lambda r: r["out"] == "1\n"),
  ("js page events", 'doc = .js~page~document; box = doc~createElement("input"); box~type = "checkbox"; doc~body~appendChild(box)\n'
                     'h = .js~handler(.nil, "string", "preventDefault"); box~addEventListener("click", h)\n'
                     'box~click; ev = .js~nextEvent(5); e = ev~arguments[1]\n'
                     'say ev~arguments~items e~type e~defaultPrevented box~checked (e~target == box) (e~currentTarget == .nil)\n'
                     'box~removeEventListener("click", h); box~click; say .js~nextEvent(0.3) box~checked\n'
                     'do; x = .js~handler(.nil, "x", "noSuchOption")\n'
                     'catch c = syntax; say c~message; end; box~remove\n'
                     '::requires "js.cls"', {"js": {"page": True}},
     lambda r: r["out"].startswith("1 click 1 0 1 1\nThe NIL object 1\n.js~handler: unknown option noSuchOption")),
  ("js page latest", 'b = .js~page~document~body; h = .js~handler(.nil, "string", "latest"); b~addEventListener("x", h)\n'
                     'w = .js~page; do i = 1 to 20; b~dispatchEvent(w~CustomEvent~new("x", w~eval("({detail: " i "})"))); end\n'
                     'say .js~nextEvent(2)~arguments[1]~detail .js~nextEvent(0.2); b~removeEventListener("x", h)\n'
                     '::requires "js.cls"', {"js": {"page": True}},
     lambda r: r["out"] == "20 The NIL object\n"),
]

# sessions (start) and calls from the page: async JavaScript run in the page,
# whose value is checked
JS_CASES = [
  ("session eval", '''
    const out = [], r = [];
    const s = await rexxLib.start({ onOut: (t) => out.push(t), onErr: (t) => out.push('E:' + t) });
    r.push(await s.eval('return 1 + 2'));
    r.push(await s.eval('use arg a, b; return a * b', 6, 7));
    r.push(String(await s.eval('say "hi"')));
    const dbl = await s.routine('double', 'use arg x; return x * 2');
    r.push(await dbl.call(21));
    const p = await s.loadPackage('bank.cls', '::class Account public\\n::attribute balance\\n' +
      '::method init; expose balance; use arg balance\\n::method deposit; expose balance; use arg n; balance += n; return balance');
    const acct = await (await p.findClass('Account')).new(100);
    r.push(await acct.deposit(50));
    r.push(await s.eval('return .Account~new(7)~balance'));
    await s.eval('::routine twice public\\nuse arg x; return x * 2');
    r.push(await s.eval('return twice(8)'));
    try { await s.eval('return 1 + "a"'); } catch (e) { r.push(e.name + ' ' + /Error 41/.test(e.message)); }
    try { await s.eval('say 1 +'); } catch (e) { r.push('syntax ' + /Error 35/.test(e.message)); }
    r.push((await Promise.all([1, 2, 3, 4].map((i) => s.eval('call SysSleep 0.0' + (5 - i) + '; return ' + i)))).join(','));
    s.stop();
    const d = await s.done;
    return { r, out: out.join(''), stopped: d.stopped };
  ''', lambda v: v["r"][:9] == ['3', '42', 'undefined', '42', '150', '7', '16', 'RexxError true', 'syntax true']
       and v["r"][9] == '1,2,3,4' and v["out"] == "hi\n" and v["stopped"]),
  ("session commands", '''
    const r = [];
    const up = async (cmd, ctx) => { const x = await ctx.getVar('X'); await ctx.setVar('Y', x + '!');
      await (await ctx.output()).lineout(cmd.toUpperCase()); return 3; };
    const s = await rexxLib.start({ js: { page: true }, commandEnvironments: { UP: up } });
    r.push(await s.eval('x = "hi"; address up "abc" with output stem o.; return rc y o.1'));
    r.push(String(await s.addCommandEnvironment('low', (c) => c.toLowerCase())));
    r.push(await s.eval('address low "ABC"; return rc'));
    const covered = await s.addCommandEnvironment('LOW', (c) => 'top ' + c);
    r.push(await s.eval('address low "ABC"; return rc'));
    r.push(String(covered === await s.eval('return .CommandHandler~handlers("LOW")[2]')));
    r.push(String((await s.removeCommandEnvironment('low')) !== covered));
    r.push(await s.eval('address low "ABC"; return rc'));
    await s.addCommandEnvironment('BAD', () => { throw new TypeError('page'); });
    r.push(await s.eval('do; address bad "x"; return "no error"\\n' +
      'catch c = syntax; return c~code c~additional[2]~message; end'));
    await s.removeCommandEnvironment('LOW');
    r.push(await s.eval('address low "x"; return rc'));
    try { await s.addCommandEnvironment('N', null); r.push('no error'); } catch (e) { r.push(e.name + ' ' + e.code); }
    try { await s.removeCommandEnvironment('NOPE'); r.push('no error'); } catch (e) { r.push(e.name + ' ' + e.code); }
    s.stop();
    let failed;
    try { await rexxLib.start({ js: { page: true }, commandEnvironments: { BAD: 42 } }); failed = 'started'; }
    catch (e) { failed = e.name + ' ' + e.code; }
    r.push(failed);
    return r;
  ''', lambda v: v == ['3 hi! ABC', 'null', 'abc', 'top ABC', 'true', 'true', 'abc', '98.900 page', '30',
                       'RexxError 93.900', 'RexxError 98.956', 'RexxError 93.900']),
  ("session page", '''
    const s = await rexxLib.start({ js: { page: true } });
    await s.eval('d = .js~page~document; b = d~createElement("button"); b~id = "rx"; d~body~appendChild(b)\\n' +
      'b~addEventListener("click", .js~handler(.clicker~new, "click"))\\n' +
      '::class clicker\\n::method click; use arg e; e~target~textContent = "clicked" e~type');
    document.getElementById('rx').click();
    for (let i = 0; i < 100 && document.getElementById('rx').textContent === ''; i++) await new Promise((r) => setTimeout(r, 20));
    const text = document.getElementById('rx').textContent;
    document.getElementById('rx').remove();
    let late;
    const pending = s.eval('call SysSleep 5');
    s.stop();
    try { await pending; late = 'resolved'; } catch (e) { late = e.message; }
    return { text, late };
  ''', lambda v: v["text"] == "clicked click" and "has ended" in v["late"]),
]

fails = 0; ran = 0
with sync_playwright() as p:
    b = p.chromium.launch(args=["--no-sandbox"])
    pg = b.new_page()
    pg.goto("http://127.0.0.1:8001/web-api.html")
    ready = pg.evaluate("window.rexxReady")
    if ready is not True:
        print("FAIL load:", ready); sys.exit(1)
    only = os.environ.get("ONLY")
    for name, src, opts, check in CASES:
        if only and only not in name: continue
        try:
            r = pg.evaluate("([s, o]) => window.rexxRun(s, o)", [src, opts])
        except Exception as e:
            r = {"exception": str(e)}
        try: ok = check(r)
        except Exception: ok = False
        fails += not ok; ran += 1
        print(("ok  " if ok else "FAIL"), f"{name:20}", json.dumps(r, ensure_ascii=False)[:300] if not ok or os.environ.get("SHOW") else f"{r.get('ms')} ms")
    for name, body, check in JS_CASES:
        if only and only not in name: continue
        t0 = time.time()
        try:
            v = pg.evaluate("async () => {" + body + "}")
        except Exception as e:
            v = {"exception": str(e)}
        try: ok = check(v)
        except Exception: ok = False
        fails += not ok; ran += 1
        print(("ok  " if ok else "FAIL"), f"{name:20}", json.dumps(v, ensure_ascii=False)[:400] if not ok or os.environ.get("SHOW") else f"{round((time.time() - t0) * 1000)} ms")
    # <script type="text/rexx">: a page of its own
    if not only or only in "rexx scripts":
        logs = []
        sp = b.new_page()
        sp.on("console", lambda m: logs.append(m.text))
        sp.goto("http://127.0.0.1:8001/web-scripts.html")
        try:
            v = sp.evaluate("async () => { const s = await ooRexx.scripts; "
                            "for (let i = 0; i < 100 && document.getElementById('out').textContent.split('|').length < 4; i++) "
                            "await new Promise((r) => setTimeout(r, 20)); "
                            "return {text: document.getElementById('out').textContent, more: await s.eval('return .Greeter~new~hello(\"JS\")')}; }")
        except Exception as e:
            v = {"exception": str(e)}
        v["logs"] = logs
        ok = (v.get("text") == "Hello, page|from src 3|Hello, second|later" and v.get("more") == "Hello, JS"
              and any("REXXout>said by script 1" in l for l in logs) and any("script 3" in l and "Error 35" in l for l in logs))
        fails += not ok; ran += 1
        print(("ok  " if ok else "FAIL"), f"{'rexx scripts':20}", json.dumps(v, ensure_ascii=False)[:600] if not ok or os.environ.get("SHOW") else "")
        sp.close()
    # ?rexx-debug=1: ooRexx.js loads ooRexx-debugger.js (here a stand-in) first
    if not only or only in "rexx scripts debug":
        logs = []
        sp = b.new_page()
        sp.on("console", lambda m: logs.append(m.text))
        sp.goto("http://127.0.0.1:8001/web-scripts.html?rexx-debug=1")
        try:
            v = sp.evaluate("async () => { const s = await ooRexx.scripts; "
                            "for (let i = 0; i < 100 && document.getElementById('out').textContent.split('|').length < 4; i++) "
                            "await new Promise((r) => setTimeout(r, 20)); "
                            "return {text: document.getElementById('out').textContent, calls: ooRexx.debugger.calls, "
                            "file: await s.eval('return linein(\"/tmp/debugger.txt\")'), "
                            "seen: await s.eval('return .local~debugger.seen')}; }")
        except Exception as e:
            v = {"exception": str(e)}
        v["logs"] = logs
        ok = (v.get("text") == "Hello, page|from src 3|Hello, second|later"
              and v.get("calls") == ["prepare", "attach", "instrument script 1", "instrument http://127.0.0.1:8001/web-scripts.rex",
                                     "instrument script 3", "instrument script 4"]
              and v.get("file") == "prepared" and v.get("seen") == "3")
        fails += not ok; ran += 1
        print(("ok  " if ok else "FAIL"), f"{'rexx scripts debug':20}", json.dumps(v, ensure_ascii=False)[:600] if not ok or os.environ.get("SHOW") else "")
        sp.close()
    b.close()
srv.terminate()
print(f"== {ran - fails} passed, {fails} failed")
sys.exit(1 if fails else 0)

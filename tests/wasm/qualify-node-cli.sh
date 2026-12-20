#!/usr/bin/env bash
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
# Qualification of the Node command line (the target rexx_node), with
# assertions: exit status 0 and "QUALIFICATION PASS" only if every check
# passes; otherwise "QUALIFICATION FAIL (n): ..." and exit status 1.
#
# Usage: tests/wasm/qualify-node-cli.sh BIN_NODE
#   BIN_NODE: bin-node, the output of the target rexx_node (with the rexx,
#   rexxc, rxqueue and rxsubcom launchers), e.g. /tmp/oorexx-wasm-build/bin-node
# Needs node and python3.  Uses the TCP/UDP ports 50110-50119 on 127.0.0.1.
set -uo pipefail
NB=$(cd "${1:?usage: qualify-node-cli.sh BIN_NODE}" && pwd)
[[ -x $NB/rexx ]] || { echo "no $NB/rexx (build the target rexx_node)" >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
# GNU timeout (Linux coreutils); on macOS Homebrew's coreutils also has gtimeout
TIMEOUT=$(command -v timeout || command -v gtimeout) || { echo 'qualification needs GNU timeout (macOS: brew install coreutils)' >&2; exit 2; }
export NB
X="\"$NB/rexx\""
PASSED=0; FAILED=()

# check TITLE REGEX... -- SHELL-SNIPPET
# Runs the snippet (bash, in a scratch directory, 90 s timeout) and prints
# its output; every REGEX must match some line of the output (stdout+stderr)
# and the exit status must be 0.  A REGEX starting with '!' must match no line.
check() {
  local title=$1; shift
  local pats=() p miss=() out rc
  while [[ $1 != -- ]]; do pats+=("$1"); shift; done; shift
  out=$(cd "$T" && "$TIMEOUT" 90 bash -c "$1" 2>&1); rc=$?
  for p in "${pats[@]}"; do
    if [[ $p == !* ]]; then grep -Eq -- "${p:1}" <<<"$out" && miss+=("no /${p:1}/")
    else grep -Eq -- "$p" <<<"$out" || miss+=("/$p/"); fi
  done
  (( rc == 0 )) || miss+=("exit status $rc")
  if (( ${#miss[@]} )); then
    FAILED+=("$title"); printf 'FAIL  %s\n      expected: %s\n' "$title" "${miss[*]}"
    tail -n 8 <<<"$out" | sed 's/^/      | /'
  else
    PASSED=$((PASSED+1)); printf 'ok    %s\n' "$title"
  fi
}

# --- host files, environment, external commands, rexxc
cat > "$T/cmds.rex" <<'EOF'
'echo hi'; say 'rc='rc
address system 'exit 3'; say 'rc='rc
address system 'printf "a\nb\n"' with output stem o.; say 'stem='o.0 o.2
EOF
check "host files + environment" '^hola$' '^env=xyz$' -- \
  "QTEST_VAR=xyz $X -e 'call lineout \"$T/h.txt\",\"hola\"; call lineout \"$T/h.txt\"; say linein(\"$T/h.txt\"); say \"env=\"value(\"QTEST_VAR\",,\"ENVIRONMENT\")' && test -f '$T/h.txt'"
# --- rxunixsys is in no WebAssembly build: it fails as any library that is not there
check "rxunixsys does not load" '^load=0 func=1$' '98\.903: .*rxunixsys' '!^loaded' -- \
  'printf "say \"loaded\"\n::requires \"rxunixsys\" library\n" > unixsys.rex
   '"$X"' -e "say \"load=\".context~package~loadLibrary(\"rxunixsys\") \"func=\"RxFuncAdd(\"SysGetpid\", \"rxunixsys\", \"SysGetpid\")"
   '"$X"' unixsys.rex || true'

# --- SysVersion() as native ooRexx on this machine; wasmsystem.cls, found
# next to rexx.img as a native installation's classes are
cat > "$T/wsys.rex" <<'EOF'
say 'SysVersion='SysVersion()
w = .WasmSystem
say w~toolchain w~toolchainVersion w~target
say w~runtime w~runtimeVersion
say w~host w~hostVersion
::requires 'wasmsystem.cls'
EOF
WSYS_OS=$(node -e 'const os = require("os"); console.log((os.type() === "Windows_NT" ? "Windows" : os.type()) + " " + os.release())')
check "SysVersion and wasmsystem.cls" "^SysVersion=$WSYS_OS\$" '^Emscripten [0-9.]+ wasm32-emscripten$' \
  "^V8 $(node -p process.versions.v8)\$" "^NODE $(node -p process.versions.node)\$" -- "$X wsys.rex"
check "external commands: output, rc, ADDRESS WITH" '^hi$' '^rc=0$' '^rc=3$' '^stem=2 b$' -- "$X cmds.rex"
check "host errno values (stream ERROR:2)" '^ERROR:2$' -- \
  "$X -e 'say stream(\"$T/no/such/dir/x\", \"c\", \"open read\")'"
# --- LINES() / CHARS() on the host's stdin (ioctl FIONREAD answered in node-pre.js)
printf 'uno\ndos\ntres\n' > "$T/in3.txt"
check "LINES() on stdin: terminal-less, empty, pipe, file, loop" '^devnull=0$' '^empty=0$' '^pipe=1$' '^file=1 chars=13$' '^loop=3$' -- \
  "printf 'devnull='; $X -e 'say lines()' </dev/null; printf 'empty='; true | $X -e 'say lines()'; printf 'pipe='; cat in3.txt | $X -e 'say lines()'; printf 'file='; $X -e 'say lines() \"chars=\"chars()' < in3.txt; printf 'loop='; cat in3.txt | $X -e 'n = 0; do while lines() > 0; parse pull l; n = n + 1; end; say n'"
check "rexxtry next to rexx (rexx rexxtry)" '^42$' -- "cd / && printf 'say 6*7\\nexit\\n' | $X rexxtry"
check ".RexxInfo~executable" "^$NB/rexx\$" -- "$X -e 'say .RexxInfo~executable'"
check "rexxc compile + run" '^compiled ok$' -- \
  "echo 'say \"compiled ok\"' > c.rex && \"$NB/rexxc\" c.rex c.rxc >/dev/null && $X c.rxc"
# --- SIGINT, SIGTERM: a HALT, as natively (node-pre.js, orxWasmSignal());
# each program writes the file named by its argument once it runs
cat > "$T/halt1.rex" <<'EOF'
signal on halt name halted
call time 'R'
call lineout arg(1), 'ready'; call lineout arg(1)
call SysSleep 30
say 'not halted'
exit 1
halted:
  say 'HALT result='result 'quick=' || (time('E') < 10)
  exit 0
EOF
cat > "$T/halt2.rex" <<'EOF'
call lineout arg(1), 'ready'; call lineout arg(1)
do forever; nop; end
EOF
sig() {  # sig SIGNAL PROGRAM: runs it, sends it SIGNAL once it runs, waits
  rm -f "$T/ready"; "$NB/rexx" "$T/$2" "$T/ready" & local p=$!
  while [[ ! -s $T/ready ]]; do sleep 0.1; done
  kill -$1 $p; wait $p
}
export -f sig; export T
check "SIGINT and SIGTERM raise HALT, which ends a SysSleep at once" '^HALT result=4 quick=1$' '^term: HALT result=4 quick=1$' -- \
  "sig INT halt1.rex; printf 'term: '; sig TERM halt1.rex"
check "an untrapped HALT ends the program (Error 4); SIGQUIT still ends the process" \
  '^Error 4\.1: +Program interrupted with HALT condition\.$' '^status=252$' '^quit=131$' -- \
  "sig INT halt2.rex; echo status=\$?; sig QUIT halt2.rex; echo quit=\$?"

# --- RexxAPI daemon shared between processes
cat > "$T/parent.rex" <<'EOF'
queue 'parent'
address system '"'value('NB',,'ENVIRONMENT')'/rexx" child.rex'
EOF
cat > "$T/child.rex" <<'EOF'
parse pull x; say 'child got=' || x
EOF
check "rxapi daemon: named queue across processes + rxqueue" '^queued=2 first=X$' -- \
  "$X -e 'call rxqueue \"create\",\"QUALIFYQ\"' >/dev/null; printf 'x\\ny\\n' | \"$NB/rxqueue\" QUALIFYQ && $X -e 'call rxqueue \"set\",\"QUALIFYQ\"; n=queued(); pull a; say \"queued=\"n \"first=\"a; call rxqueue \"set\",\"SESSION\"; call rxqueue \"delete\",\"QUALIFYQ\"'"
check "rxapi daemon: session queue parent -> child" '^child got=parent$' -- "$X parent.rex"
check "in-process RexxAPI (ORX_WASM_RXAPI=inprocess)" '^2$' -- \
  "ORX_WASM_RXAPI=inprocess $X -e 'push 1; queue 2; say queued()'"

# --- real TCP/UDP sockets, name resolution
cat > "$T/server.rex" <<'EOF'
-- echo server: accepts N connections on 127.0.0.1:port, echoes one message each
parse arg port n
s = .socket~new; s~setOption('SO_REUSEADDR', 1)
if s~bind(.inetaddress~new('127.0.0.1', port)) < 0 then do; say 'bind failed' s~errno; exit 1; end
if s~listen(5) < 0 then do; say 'listen failed' s~errno; exit 1; end
say 'listening'
do n
  cs = s~accept
  if cs == .nil then do; say 'accept failed' s~errno; exit 1; end
  cs~send(cs~recv(65536)); cs~close
end
s~close
::requires 'socket.cls'
EOF
cat > "$T/client.rex" <<'EOF'
parse arg host port msg
c = .socket~new
if c~connect(.inetaddress~new(host, port)) < 0 then do; say 'connect failed' c~errno; exit 1; end
c~send(msg); say 'echo='c~recv(65536); c~close
::requires 'socket.cls'
EOF
cat > "$T/threads.rex" <<'EOF'
-- server thread and client in one process; 256 KiB echo
srv = .socket~new; srv~setOption('SO_REUSEADDR', 1)
srv~bind(.inetaddress~new('127.0.0.1', arg(1))); srv~listen(1)
.echoer~new(srv)
c = .socket~new; c~connect(.inetaddress~new('127.0.0.1', arg(1)))
big = xrange()~copies(1024); c~send(big)
got = .mutablebuffer~new
do while got~length < big~length
  d = c~recv(65536); if d == .nil | d == '' then leave; got~append(d)
end
say 'same=' || (got~string == big) 'len=' || got~length
::class echoer
::method init
  use arg srv; reply
  cs = srv~accept; total = 0
  do while total < 262144; d = cs~recv(65536); if d == .nil | d == '' then leave; cs~send(d); total += d~length; end
  cs~close; srv~close
::requires 'socket.cls'
EOF
cat > "$T/timeout.rex" <<'EOF'
s = .socket~new; s~setOption('SO_REUSEADDR', 1)
say 'set='s~setOption('SO_RCVTIMEO', 300) 'get='s~getOption('SO_RCVTIMEO')
s~bind(.inetaddress~new('127.0.0.1', arg(1))); s~listen(1)
call time 'R'; cs = s~accept
say 'accept='cs 'errno='s~errno 'elapsed='format(time('E'),,1)
r.0 = 1; r.1 = s~string
say 'select='SockSelect('r.', , , 0.2)
::requires 'socket.cls'
EOF
cat > "$T/udp.rex" <<'EOF'
-- UDP: receive one datagram on port, send it back upper-cased (or send+receive)
parse arg mode port
u = .socket~new(, 'SOCK_DGRAM')
if mode = 'serve' then do
  u~bind(.inetaddress~new('127.0.0.1', port)); say 'bound'
  from = .inetaddress~new('0.0.0.0', 0); d = u~recvfrom(100, from)
  a.!family = 'AF_INET'; a.!addr = from~address; a.!port = from~port
  call SockSendTo u~string, d~upper, 'a.!'
end
else do
  a.!family = 'AF_INET'; a.!addr = '127.0.0.1'; a.!port = port
  call SockSendTo u~string, 'hello udp', 'a.!'
  say 'reply='u~recvfrom(100, .inetaddress~new('0.0.0.0', 0))
end
u~close
::requires 'socket.cls'
EOF
cat > "$T/dns.rex" <<'EOF'
say 'localhost='SockGetHostByName('localhost', 'h.') h.addr
say 'invalid='SockGetHostByName('no-such-host.invalid', 'x.')
say 'reverse='SockGetHostByAddr('127.0.0.1', 'r.') r.name
say 'hostname='.socket~gethostname
say 'hostid='.socket~gethostid
::requires 'socket.cls'
EOF
check "sockets: server and client in separate processes" '^echo=ping$' -- \
  "$X server.rex 50110 1 & sleep 1.5; $X client.rex 127.0.0.1 50110 ping; wait"
check "sockets: localhost, server thread, 256 KiB echo" '^same=1 len=262144$' -- "$X threads.rex 50111"
check "sockets: SO_RCVTIMEO ends a blocking accept" '^set=0 get=300$' '^accept=The NIL object errno=EWOULDBLOCK elapsed=0\.[3-5]$' '^select=0$' -- \
  "$X timeout.rex 50112"
check "sockets: interop with a Python TCP client" '^py got b.pong.$' -- \
  "$X server.rex 50113 1 & sleep 1.5; python3 -c \"import socket; c=socket.create_connection(('127.0.0.1',50113)); c.sendall(b'pong'); print('py got', c.recv(100))\"; wait"
check "sockets: UDP between processes" '^reply=HELLO UDP$' -- \
  "$X udp.rex serve 50114 & sleep 1.5; $X udp.rex send 50114; wait"
check "name resolution (host resolver)" '^localhost=1 127\.0\.0\.1$' '^invalid=0$' '^reverse=1 ' "^hostname=$(hostname)\$" '^hostid=[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' -- \
  "$X dns.rex"

# --- JavaScript objects (js.cls, realm "node")
mkdir -p "$T/node_modules/qmod"
echo 'module.exports = { greet: (n) => "hi " + n, Counter: class { constructor() { this.n = 0 } inc() { return ++this.n } } };' \
  > "$T/node_modules/qmod/index.js"
echo 'export const twice = (x) => 2 * x;' > "$T/esm.mjs"
cat > "$T/js.rex" <<'EOF'
say .js .js~Math~max(3, 7) .js~process~platform
q = .js~require("qmod"); say q~greet("rexx")
c = q~Counter~new; c~inc; say "count="c~inc
m = .js~import("./esm.mjs")~await; say "twice="m~twice(.js~num(21))
fs = .js~require("node:fs"); say "exists="fs~existsSync("js.rex")
say "await=".js~eval("new Promise(r => setTimeout(() => r('later'), 50))")~await
signal on syntax; .js~JSON~parse("{")
syntax: say "error="condition("O")~code condition("O")~additional[2]~name
::requires "js.cls"
EOF
check "JavaScript objects: require (npm), import, await, errors" '^a JSObject \(global, node\) 7 ' '^hi rexx$' '^count=2$' \
  '^twice=42$' '^exists=1$' '^await=later$' '^error=98\.900 SyntaxError$' -- "$X js.rex"

# handlers: an HTTP server answered from Rexx (a synchronous handler, run on
# its own thread as each request comes), a comparator for sort (run on the
# thread that sorts); queued: several threads taking events, release; the
# program's end ends the process although the server still listens
cat > "$T/jsev.rex" <<'EOF'
srv = .js~require("node:http")~createServer(.js~handler(.web~new, "request"))
srv~listen(0, "127.0.0.1")
do while srv~address == .nil; call SysSleep 0.05; end
do i = 1 to 3
  say .js~fetch("http://127.0.0.1:"srv~address~port"/q?i="i)~await~text~await
end
a = .js~newArray(.js~num(3), .js~num(1), .js~num(2)); a~sort(.js~handler(.web~new, "compare"))
say "sorted="a~join(",")
h = .js~handler(.nil, "string", "queued"); t = .js~setInterval(h, 5)
w = .array~new; do i = 1 to 3; w[i] = .taker~new~start("take"); end
n = 0; do i = 1 to 3; n += w[i]~result; end
h~release; call SysSleep 0.05; say "taken="n "after release:" .js~nextEvent(0.2)
::requires "js.cls"
::class web
::method request
  use arg req, res
  res~end("rexx answered" req~method req~url)
::method compare
  use arg x, y
  return .js~num(x - y)
::class taker
::method take
  n = 0; do 5; if .js~nextEvent(5) \== .nil then n += 1; end
  return n
EOF
cat > "$T/jsover.rex" <<'EOF'
m = .js~Map~new; m~set("a", 1); m~set("b", 2)
do with index k item v over m; call charout , k"="v" "; end; say
do with index i item v over .js~JSON~parse('["x","y"]'); call charout , i"="v" "; end; say
do with index k item v over .js~JSON~parse('{"p":7}'); say k"="v; end
signal on syntax; do x over .js~newObject; end
syntax: say "over object:" (condition("O")~message~pos("not iterable") > 0)
et = .js~EventTarget~new; et~addEventListener("e", .js~handler(.nil, "string", "latest"))
do i = 1 to 5; et~dispatchEvent(.js~CustomEvent~new("e", .js~newObject(.directory~of(("detail", i))))); end
ev = .js~nextEvent(1); say "latest detail="ev~arguments[1]~detail "then:" .js~nextEvent(0.1)
e2 = .js~EventTarget~new; e2~addEventListener("e", .js~handler(.nil, "string", "max 2"))
do i = 1 to 5; e2~dispatchEvent(.js~CustomEvent~new("e", .js~newObject(.directory~of(("detail", i))))); end
call charout , "max 2:"; do forever; ev = .js~nextEvent(0.1); if ev == .nil then leave; call charout , "" ev~arguments[1]~detail; end; say
signal on syntax name badmax; x = .js~handler(.nil, "string", "max 0")
badmax: say "max 0:" (condition("O")~message~pos("whole number > 0") > 0)
e3 = .js~EventTarget~new; h = .js~handler(.nil, "string", "queued"); e3~addEventListener("e", h)
do i = 1 to 3; e3~dispatchEvent(.js~CustomEvent~new("e", .js~newObject(.directory~of(("detail", i))))); end
h~release; e3~dispatchEvent(.js~CustomEvent~new("e", .js~newObject(.directory~of(("detail", 4)))))
e3~addEventListener("e", h)        -- the same function: pinned again
e3~dispatchEvent(.js~CustomEvent~new("e", .js~newObject(.directory~of(("detail", 5)))))
call charout , "after release:"; do forever; ev = .js~nextEvent(0.1); if ev == .nil then leave; call charout , "" ev~arguments[1]~detail; end; say
::requires "js.cls"
EOF
check "JavaScript iteration (DO OVER, DO WITH), event options latest and max, release" '^a=1 b=2 $' '^1=x 2=y $' '^p=7$' \
  '^over object: 1$' '^latest detail=5 then: The NIL object$' '^max 2: 4 5$' '^max 0: 1$' '^after release: 5$' -- "$X jsover.rex"

# arrays count from 1 (o[i], o[i] = v, AT, PUT, DO WITH); Array's own methods found
# case-insensitively; box/unbox with BSF4ooRexx's type indicators
cat > "$T/jsarr.rex" <<'EOF'
a = .js~newArray("a", "b", "c")
say "get:" a[1] a[3] (a[4] == .js~undefined) a~length
a[2] = "X"; a[4] = "d"; say "put:" a~join("-") a~indexOf("X") a~slice(1)~join("")
call charout , "with:"; do with index i item v over a; call charout , "" i"="v"="a[i]; end; say
signal on syntax; say a[0]
syntax: say "index 0:" (condition("O")~message~pos("count from 1") > 0)
say "typed:" .js~Uint8Array~of(7, 8, 9)[3] "methods:" a~includes("d") a~reverse~join("") a~js.invokeStrict("at", -1)
a~put("e", 5); say "at/put:" a~at(1) a~at(5) a[5] a~length (a~at(6) == .js~undefined)
tf = .js~eval("(...v) => v.map((x) => typeof x).join(' ')")
say "box:" tf~call(.nil, .js~box("bo", 1), .js~box("Int", 7), .js~box("BIG", "123456789012345678901"), -
  .js~box("st", 5), .js~box("n", "1.5"), .js~box("Ch", "z"), .js~box("o", .nil), 5)
say "unbox:" .js~unbox(.js~box("BOOLEAN", .true)) .js~unbox(.js~box("sh", -5)) .js~unbox(.js~Number~new(3)) .js~unbox("plain")
signal on syntax name b1; x = .js~box("BYTE", 300)
b1: say "byte 300:" (condition("O")~message~pos("cannot be a BYte") > 0)
signal on syntax name b2; x = .js~box("B", 1)
b2: say "type B:" (condition("O")~message~pos("unknown type") > 0)
::requires "js.cls"
EOF
check "JavaScript arrays from 1, Array methods, box and unbox" '^get: a c 1 3$' '^put: a-X-c-d 1 Xcd$' \
  '^with: 1=a=a 2=X=X 3=c=c 4=d=d$' '^index 0: 1$' '^typed: 9 methods: 1 dcXa a$' '^at/put: d e e 5 1$' \
  '^box: boolean number bigint string number string object string$' '^unbox: 1 -5 3 plain$' '^byte 300: 1$' '^type B: 1$' -- "$X jsarr.rex"

check "JavaScript events: HTTP server in Rexx, threads, release, exit" '^rexx answered GET /q\?i=1$' \
  '^rexx answered GET /q\?i=3$' '^sorted=1,2,3$' '^taken=15 after release: The NIL object$' -- "$X jsev.rex"

# --- Rexx objects in JavaScript (RexxProxy, portable test), and their release:
# a proxy JavaScript collects gives its Rexx object back to Rexx's collector
check "JavaScript objects: Rexx objects in JavaScript (RexxProxy)" '^29 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-proxy.rex'"
# --- errors both ways (RexxError's fields and cause, additional[3]) and text
# (no U+FFFD: a string that is not UTF-8, or not well-formed, is an error)
check "JavaScript objects: errors both ways, and text" '^105 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-errors.rex'"
# --- booleans: .LogicalWrapper (logicalwrapper.cls) both ways across the bridge
check "JavaScript objects: booleans both ways (.LogicalWrapper)" '^25 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-booleans.rex'"
# --- the shape of an Array: sparse keeps its size, multi-dimensional nested;
# copies keep cycles and sharing, and more than 1000 deep is an error
check "JavaScript objects: the shape of an Array (sparse, multi-dimensional, cycles, subclasses, .js~ref)" '^36 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-arrays.rex'"
# --- the text of a number: ooRexx's x + 0 under NUMERIC DIGITS 17, -0 kept,
# nan/+infinity/-infinity; .js~num reads every form back
check "JavaScript objects: the text of a number (float text)" '^27 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-floats.rex'"
cat > "$T/jsgc.rex" <<'EOF'
f = .js~Function~new("o", "return 1")
do i = 1 to 300; x = f~call(.nil, .Gone~new); end
gc = .js~Function~new("globalThis.gc(); return 1")
do 5; x = gc~call(.nil); call SysSleep 0.1; end
call SysSleep 0.3; x = .js~Math~max(1, 2)      -- a request: the releases are done
do k = 1 to 30; a = .array~new; do j = 1 to 50000; a[j] = .mutableBuffer~new(copies("x", 50)); end; drop a; end
call SysSleep 0.1
::requires "js.cls"
::class Gone
::method uninit
  say "uninit"
EOF
check "JavaScript objects: a collected RexxProxy lets its Rexx object go" '^300$' -- \
  "NODE_OPTIONS=--expose-gc $X jsgc.rex | grep -c '^uninit$'"
cat > "$T/jshgc.rex" <<'EOF'
f = .js~Function~new("h", "return 1")
do i = 1 to 300; x = f~call(.nil, .js~handler(.Gone~new, "X")); end
gc = .js~Function~new("globalThis.gc(); return 1")
do 5; x = gc~call(.nil); call SysSleep 0.1; end
call SysSleep 0.3; x = .js~Math~max(1, 2)      -- a request: the releases are done
do k = 1 to 30; a = .array~new; do j = 1 to 50000; a[j] = .mutableBuffer~new(copies("x", 50)); end; drop a; end
call SysSleep 0.1
::requires "js.cls"
::class Gone
::method uninit
  say "uninit"
EOF
check "JavaScript objects: a handler whose function JavaScript collects is released" '^300$' -- \
  "NODE_OPTIONS=--expose-gc $X jshgc.rex | grep -c '^uninit$'"
# a proxy's crossings count both ways: one that comes back to Rexx (a result,
# an argument, the target of a message) keeps its object while JavaScript holds
# it, and lets it go when JavaScript collects it
cat > "$T/jsrgc.rex" <<'EOF'
keep = .js~Function~new("o", "(globalThis.kept ||= []).push(o); return o")
back = .js~Function~new("o", "return o")
send = .js~Function~new("o", "return o.ping()")
do i = 1 to 300; o = .Gone~new; x = keep~call(.nil, o); do 3; x = back~call(.nil, o); x = send~call(.nil, o); end; end
drop o x
gc = .js~Function~new("globalThis.gc(); return 1")
do 5; y = gc~call(.nil); call SysSleep 0.1; end
call SysSleep 0.3; y = .js~Math~max(1, 2)
do k = 1 to 10; a = .array~new; do j = 1 to 50000; a[j] = .mutableBuffer~new(copies("x", 50)); end; drop a; end
call SysSleep 0.1
say "held"
forget = .js~Function~new("globalThis.kept = undefined; return 1"); y = forget~call(.nil)
do 5; y = gc~call(.nil); call SysSleep 0.1; end
-- V8 runs finalizers as a task of its own, when it has time: give it some,
-- and a request after each wait (the releases are done at a request)
do 4
  do k = 1 to 5; a = .array~new; do j = 1 to 50000; a[j] = .mutableBuffer~new(copies("x", 50)); end; drop a; end
  call SysSleep 0.3; y = gc~call(.nil); call SysSleep 0.2; y = .js~Math~max(1, 2)
end
do k = 1 to 30; a = .array~new; do j = 1 to 50000; a[j] = .mutableBuffer~new(copies("x", 50)); end; drop a; end
call SysSleep 0.1
say "dropped"
::requires "js.cls"
::class Gone
::method ping
  return 1
::method uninit
  say "uninit"
EOF
check "JavaScript objects: a RexxProxy that comes back stays while JavaScript holds it" '^held$' -- \
  "NODE_OPTIONS=--expose-gc $X jsrgc.rex | sed -n '1p'"
check "JavaScript objects: ... and goes when JavaScript collects it" '^300$' -- \
  "NODE_OPTIONS=--expose-gc $X jsrgc.rex | sed -n '/^held$/,/^dropped$/p' | grep -c '^uninit$'"
# a Rexx condition let through JavaScript comes back as itself even when
# JavaScript collects its RexxProxy before Rexx reads the reply (forced GC,
# four processes on the CPUs at once)
cat > "$T/jsrace.rex" <<'EOF'
.js~globalThis["thing"] = .Thing~new
g = .js~Function~new("globalThis.__gcTimer = setInterval(() => gc(), 0)"); x = g~call(.nil)
f = .js~Function~new("return globalThis.thing.fails()")
bad = 0
do i = 1 to 5000
  if once(f) \== "41.1" then bad += 1
end
g = .js~Function~new("clearInterval(globalThis.__gcTimer)"); x = g~call(.nil)
say "not as themselves:" bad
exit
once: procedure
  use arg f
  signal on syntax name s
  x = f~call(.nil)
  return "no error"
s: return condition("O")~code
::requires "js.cls"
::class Thing
::method fails
  return 1 + "a"
EOF
check "JavaScript objects: a condition through JavaScript under GC pressure, as itself" '^not as themselves: 0$' -- \
  "for k in 1 2 3 4; do NODE_OPTIONS=--expose-gc $X jsrace.rex > jsrace.\$k.out & done; wait; cat jsrace.*.out | sort -u"

# --- the bridge's own methods (js.), exact names, objects from names and values
cat > "$T/jsnames.rex" <<'EOF'
o = .js~newObject("method", "POST", "Mixed", 1)
say "pairs:" .js~JSON~stringify(o)
a = .js~newArray("x", "y")
say "strict:" a~js.getStrict("0") a~js.getStrict("length") a[1]
o~js.setStrict("newOne", 5)
say "set:" o["newOne"] o~js.hasProperty("newOne") o~js.hasProperty("NEWONE")
say "prefixed:" a~js.typeOf a~js.className a~js.instanceOf(.js~Array) o~js.propertyNames~makeString("L", ",")
say "invokeStrict:" a~js.invokeStrict("at", -1) .js~Math["max"]~call(.nil, 3, 9)
say "className reaches JavaScript:" .js~newObject("className", "mine")~className
::requires "js.cls"
EOF
check "JavaScript objects: js. methods, exact names, newObject(name, value, ...)" '^pairs: \{"method":"POST","Mixed":"1"\}$' \
  '^strict: x 2 x$' '^set: 5 1 0$' '^prefixed: object Array 1 method,Mixed,newOne$' '^invokeStrict: y 9$' \
  '^className reaches JavaScript: mine$' -- "$X jsnames.rex"

# --- Rexx classes extending JavaScript classes (.js~extend, portable test)
check "JavaScript objects: Rexx classes extending JavaScript classes" '^31 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-extend.rex'"
# and their pairs, released by the two collectors (no .js~detach)
check "JavaScript objects: an extending class's pairs are released by the collectors" '^9 passed, 0 failed$' '!^FAIL ' -- \
  "NODE_OPTIONS=--expose-gc timeout 300 $X '$(cd "$(dirname "$0")" && pwd)/js-extend-gc.rex'"

# --- the RexxAPI while JavaScript waits for a synchronous handler: in the
# handler (a queue, external calls: their lookup asks rxapi) and on another
# thread at the same time (its rxapi replies must not need the main thread)
cat > "$T/jsrxapi.rex" <<'EOF'
arr = .js~newArray(3, 1, 2)
.local~pulled = 0
arr~sort(.js~handler(.Cmp~new, "cmp"))
say "sorted:" arr~join(",") "pulled:" .pulled
.local~others = 0
.Other~new~start("go")
do i = 1 to 200; a = .js~newArray(3, 1, 2); a~sort(.js~handler(.Cmp~new, "plain")); end
.local~stop = 1
call SysSleep 0.2
say "loops: done" (.others > 0)
::requires "js.cls"
::class Cmp
::method cmp
  use arg a, b
  queue a; parse pull x; call SysSleep 0
  if x = a then .local~pulled += 1
  return a - b
::method plain
  use arg a, b
  return a - b
::class Other
::method go
  do while .local~stop \== 1; call SysSleep 0; queue "x"; parse pull .; .local~others += 1; end
EOF
check "JavaScript objects: the RexxAPI while JavaScript waits for a handler" '^sorted: 1,2,3 pulled: [1-9][0-9]*$' \
  '^loops: done 1$' -- "timeout 120 $X jsrxapi.rex"

# --- a logic error (here: no rexx.img) traps on a pthread; the process must
# end with a non-zero status, as native ooRexx's does
check "a logic error ends the process with a non-zero status" '^Logic error: cannot locate startup image' '^status=[1-9]' -- \
  "mkdir noimg && cp '$NB/rexx.js' '$NB/rexx.wasm' noimg/ && cd noimg && PATH=/usr/bin:/bin '$(command -v node)' rexx.js -e 'say 1'; echo status=\$?"

# --- command environments written in JavaScript (.JSCommandHandler in js.cls,
# one of the interpreter's .CommandHandlers), portable test
check "command handlers in JavaScript (.JSCommandHandler)" '^74 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/js-commands.rex'"

# --- ADDRESS FETCH (wasm/web/fetch.cls over .CommandHandler and js.cls), portable test
"$TIMEOUT" 120 python3 "$(cd "$(dirname "$0")" && pwd)/fetch-server.py" 50125 >/dev/null 2>&1 &
FETCH_SRV=$!; sleep 0.5
check "ADDRESS FETCH: requests, JSON, headers, errors, SAVE" '^45 passed, 0 failed$' '!^FAIL ' -- \
  "$X '$(cd "$(dirname "$0")" && pwd)/fetch.rex' http://127.0.0.1:50125"
kill $FETCH_SRV 2>/dev/null

echo
if (( ${#FAILED[@]} )); then
  echo "QUALIFICATION FAIL (${#FAILED[@]}): ${FAILED[*]}"
  exit 1
fi
echo "QUALIFICATION PASS ($PASSED checks)"

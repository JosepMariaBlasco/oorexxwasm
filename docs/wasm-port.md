# ooRexx 5.3 WebAssembly / RxSock development port

*Until 09/12/2026 this was `wasm/README.md` in the patched ooRexx tree; the
series no longer carries it (the build is item 5 of the tree's
`CMake-build-readme.txt`). Paths `wasm/...`, `cmake/...` and the like are of
the patched tree; `scripts/` and `tests/wasm/` are of this repository.*

Baseline: ooRexx 5.3.0, trunk r13254.  Toolchain qualification: Emscripten 6.0.12.

This development port compiles the ooRexx interpreter and API statically to
WebAssembly, builds `rexx.img` with the WASM `rexximage` executable, embeds the
image into the runtime MEMFS, and embeds the stock RxSock package into the
interpreter.  RxSock keeps its Rexx API; Emscripten SOCKFS supplies a WebSocket
transport for stream sockets in the browser, while the Node command-line build
(below) uses real TCP/UDP sockets.

## Two layers

The changes to ooRexx come in two layers.  The first is common to every
WebAssembly build, Emscripten or WASI (`ORX_WASM`, defined by CMakeLists.txt
for both; `ORX_WASI` too for WASI): static `rexx` and `rexxapi`, the API
server in-process, the embedded extension packages, libraries linked in
instead of `dlopen()` (`orx_wasm_static_libraries()`), the Linux errno values
Rexx programs see (`HOST_ERRNO`), HALT from the host (`orxWasmSignal()`),
`rexxc`, `rxqueue` and `rxsubcom` in the `rexx` executable (multi-call,
`--orx-wasm-TOOL`), and no IPO.  What the interpreter needs from its host,
external commands, the paths of `.RexxInfo` and the platform's name
(`orxWasmPlatformName()`), goes through the host
functions declared in `common/platform/hosted/SysWasmHost.hpp`: weak symbols
that a runtime defines when it has the facility.  This layer's code is in the
`platform/hosted` directories (`common/`, `interpreter/`, `rexxapi/common/`,
`utilities/rexx/`), in sources of its own that every `ORX_WASM` build
compiles, whatever its platform directory; the platform's files call them
under a short `#if defined(ORX_WASM)`, and nothing else in `platform/unix`
tells one host from another.  A host whose file names, command shell or
RexxAPI daemon are its own gives an object that answers for them
(`HostFileNames`, `HostShell`, `HostApiDaemon`); what a Windows host answers
is there too, for any host that can run on one.  The second layer is
Emscripten's: this directory's build, the browser and Node runtimes, and the
sources in the `platform/emscripten` (Node and the browsers) and
`platform/node` directories, which answer the first layer's questions.

## WASM platform policy

* the platform name (`PARSE SOURCE`, `.RexxInfo~platform`) is what runs the
  interpreter, not what it was compiled for: `NODE` under Node, `BROWSER` in
  a browser (a page or a worker) and `EMSCRIPTEN` anywhere else.  The same
  `rexx.wasm` serves them all, so it is asked at run time; whatever says it
  is Node (Deno, Bun) is `NODE`;
* `SysVersion()` is the outermost system a program can reach: under Node,
  what native ooRexx says on that machine (`Linux 6.8.0-...`,
  `Windows 10.0.26100`), and `BROWSER` in a browser;
* `wasmsystem.cls` (class `WasmSystem`, class methods only; native side
  `rxwasmsys`, linked in) says what the build and the host are:
  `toolchain` and `toolchainVersion` (`Emscripten`, `6.0.12`), `target`
  (`wasm32-emscripten`), `runtime` and `runtimeVersion` (`V8` and its
  version under Node), `host` (the first word of `PARSE SOURCE`) and
  `hostVersion` (Node's).  In a browser `runtime` names the engine (`V8`,
  `SpiderMonkey`, `JavaScriptCore`) and `runtimeVersion` and `hostVersion`
  are the null string: no answer is both true and the same in every
  browser;
* no curses / orxncurses;
* external commands: under Node run as host processes (`child_process`); in
  the browser they fail closed (RC 127);
* RexxAPI (external data queues, function and subcom registration,
  macrospace): under Node a per-user daemon shared by all WASM processes
  (`rexx.js --orx-wasm-rxapi`, `SysNodeConnection`); in the browser the server
  is linked in and reached through an in-process transport
  (`SysLoopbackConnection`);
* user identity: Emscripten has no passwd database, so `getpwnam()` and
  `getpwuid()` are wrapped to return the user the process runs as (the host
  user under Node, the synthetic user `wasm` in the browser), for `USERID()`,
  `cd ~user` and the RexxAPI;
* static `rexx` (linked `--whole-archive`, so the `_rexx_init()` constructor
  that creates the interpreter locks is kept) and `rexxapi`;
* extension packages embedded in the interpreter (no dlopen):
  rxsock, rxregexp, rxmath, rxchecksum (registered in the image), hostemu
  and rxwasmsys (registered on first request) — see
  `PackageManager::embeddedPackages`. rxunixsys is not there: a package loads
  only if all of it works, and much of this one does not on a WebAssembly
  host (users and groups, process groups, the system's name...);
  `::requires 'rxunixsys' LIBRARY` fails, as on Windows;
* the interpreter runs on a pthread (`-sPROXY_TO_PTHREAD`), so the JS main
  thread stays free to start workers and deliver WebSocket events; a pool of
  4 workers is pre-started (`-sPTHREAD_POOL_SIZE=4`);
* no Asyncify: blocking is legal on the interpreter thread;
* native WebAssembly exceptions in the standardized encoding
  (`-fwasm-exceptions -sWASM_LEGACY_EXCEPTIONS=0`, exnref; the legacy one is
  deprecated, and it makes WebKit before 26.6 miss C++ exceptions far more
  often, see the comment in cmake/wasm-emscripten.cmake): Chrome 137, Firefox 131,
  Safari 18.4, Node 22 or later;
* deep recursion raises Error 11 (Control stack full): besides the usual
  linear-stack check, `Activity::checkStackSpace()` probes the JS engine's
  native stack (where the frames really live) every few activation levels,
  with a call that recurses through wasm frames, calibrated on each thread to
  a quarter of its stack, so it works whatever the engine's frame and stack
  sizes (a JS-only probe misses Firefox's wasm stack limit);
* 8 MiB WASM stack, growable memory;
* the wall clock (`TIME`, `.DateTime`, elapsed times) with sub-millisecond
  resolution: `performance.timeOrigin + performance.now()`, where Emscripten's
  `gettimeofday()`/`CLOCK_REALTIME` are `Date.now()`, whole milliseconds;
* `rexx.img`, `socket.cls`, `streamsocket.cls` and `rxregexp.cls` preloaded
  into MEMFS.

Blocking `SockConnect`, `SockAccept`, `SockRecv`, `SockRecvFrom` and timed
`SockSelect` preserve the native RxSock contract by polling Emscripten
readiness with zero-time syscalls and sleeping between attempts (socket
syscalls are proxied to the main thread); `SO_RCVTIMEO` ends a blocking
accept/recv with `EWOULDBLOCK` as natively.
Nonblocking sockets preserve `EINPROGRESS` and readiness/SO_ERROR completion
semantics. Emscripten's fake-DNS lookup (`gethostbyname`) also runs on the
main thread (proxied since Emscripten 6.0.12), so host names resolve
consistently.

## Build

With Emscripten 6.0.12 installed through emsdk
(`./emsdk install 6.0.12 && ./emsdk activate 6.0.12`):

    OOREXX=/path/to/patched/oorexx scripts/build-wasm.sh /path/to/emsdk/upstream /tmp/oorexx-wasm-build

(or, with `emsdk_env.sh` sourced, the two commands of item 5 of
`CMake-build-readme.txt`)

The first argument can also be an extracted official `wasm-binaries.tar.xz`
(whose top level contains `install/`).  The runtime is built into
`/tmp/oorexx-wasm-build/bin` (`rexx.js`, `rexx.wasm`, `rexx.data`).

The initial CMake cache `cmake/wasm-emscripten-6.0.12-cache.cmake` records the
qualified Emscripten libc capabilities and avoids slow generic Unix probes.

## Node qualification

For offline qualification Node 22 needs a `require('ws')` provider because
Emscripten SOCKFS uses that API in Node. `tests/wasm/node-ws-compat/index.js` adapts
Node 22's built-in WHATWG WebSocket client for that purpose.

The qualification server uses Python `websockets` and accepts the Emscripten
`binary` WebSocket subprotocol:

    ./tests/wasm/qualify-node.sh /tmp/oorexx-wasm-build

It needs Python 3 with `websockets` (`python3 -m pip install websockets`;
where pip refuses to change the system Python, PEP 668, as with Homebrew's,
use a virtual environment: `python3 -m venv .venv && . .venv/bin/activate &&
python3 -m pip install websockets`) and GNU `timeout` (on macOS:
`brew install coreutils`; `gtimeout` is accepted too).

Qualified behaviours include core Rexx execution, RxSock create/close,
connect/send/recv, 5,000-byte partial stream reads, arbitrary binary strings,
finite select timeout/readiness, nonblocking EINPROGRESS completion,
connection refusal, DNS/localhost, and the unchanged `.StreamSocket` wrapper.

## Node command-line build (the target `rexx_node`)

The target `rexx_node` (`cmake/wasm-emscripten.cmake`; `wasm/build-node.sh`
until 09/12/2026) links `rexx_exe`'s objects again into
`BUILD_DIR/bin-node` as a Node-only command-line ooRexx (`-sNODERAWFS=1
-sNODERAWSOCKETS=1 -sENVIRONMENT=node`, `common/platform/node/node-pre.js`): it sees the host
file system and the host environment variables, and ADDRESS commands run as
host processes (`child_process.spawnSync` on the interpreter thread, so
concurrent Rexx threads can run commands; ADDRESS ... WITH redirection is
supported).
`bin-node/rexx` and `bin-node/rexxc` are launchers; `rexxc` is a multi-call
entry of the same `rexx.js`
(`utilities/rexx/platform/hosted/rexxc-main.cpp`).  Error numbers seen by
Rexx programs (RC of CD, stream `ERROR:n`, SysMkDir, ...) are the Linux ones,
not the WASI ones of the Emscripten libc (`HOST_ERRNO`).
Next to `rexx.js` are the portable extension classes and the Rexx Parser
(`parser.cls`, its `parser/` directory, and its utilities `highlight.rex`,
`rexxcheck.rex` and `fencedcode.rex`), as in a native installation's bin
directory.
Ctrl-C (SIGINT), SIGTERM and SIGHUP raise HALT in the running program, as
natively, instead of ending the Node process: `node-pre.js` catches them
on the JS main thread and calls `orxWasmSignal()`, which does what the native
signal handler does; a SysSleep in progress ends at once (result 4, EINTR).
SIGQUIT (Ctrl-\) still ends the process.

The RexxAPI is shared by all WASM processes of a user, as natively: the API
server runs as a daemon (`rexx.js --orx-wasm-rxapi`, started on first use,
Unix socket `$XDG_RUNTIME_DIR|$TMPDIR|/tmp/.ooRexx-5.3.0-wasm-USER.service`)
that outlives the session like `rxapi`.  `ORX_WASM_RXAPI=inprocess` keeps the
server in-process (not shared), which is also the fallback when the daemon
cannot be reached; `ORX_WASM_RXAPI_DEBUG=1` traces the transport.  The
daemon's connections live on an I/O thread of their own (a pthread in its
event loop), not on the JS main thread, so that the RexxAPI keeps working
while that thread waits for a Rexx thread.
`bin-node/rxqueue` and `bin-node/rxsubcom` are multi-call entries as well.

Sockets are real host sockets (NODERAWSOCKETS: TCP and UDP over
`node:net`/`node:dgram`), so RxSock talks to any TCP peer and listening
sockets work (bind/listen/accept, servers in other processes or threads).
`common/platform/node/node-sockets-pre.js` completes the backend where RxSock needs it
(`SO_RCVTIMEO`/`SO_SNDTIMEO` and options Node cannot apply are remembered and
reported back).  Host names are resolved by the host (`dns.lookup`, so
`/etc/hosts` and the system resolver; reverse names with `getnameinfo`), the
host name and interface address come from `node:os`
(`orxNodeResolve` in `extensions/rxsock/platform/emscripten/node-resolve.js`,
used by RxSock through `RxSockEmscripten.cpp`).

    cmake --build /tmp/oorexx-wasm-build --target rexx_node
    ./tests/wasm/qualify-node-cli.sh /tmp/oorexx-wasm-build/bin-node

The same `rexx.js` runs under Node on Windows (`nodeWindowsHost()`;
`bin-node/rexx.cmd` ... are its launchers there).  The interpreter then
gives file names as Windows does (`C:\dir\file`, `\\server\share\dir`;
`.File~separator` is `\`) and takes them with either slash, separates `PATH`-like
lists with `;` (`.File~pathSeparator`, `.RexxInfo~pathSeparator`), reads
environment variable names case-insensitively, and runs commands with `cmd.exe
/d /s /c` in the initial environment `CMD`, as ooRexx for Windows does; a
program run directly (ADDRESS PATH) is looked up as `cmd.exe` would, and a
`.cmd` or `.bat` runs through `cmd.exe`.  The RexxAPI daemon listens on a
named pipe (`\\.\pipe\.ooRexx-5.3.0-wasm-USER.service`).  `rexx.img` is found
next to `rexx.js`, and the classes through `REXX_PATH`: `rexx.js` in `PATH`
would be taken by `cmd.exe` for the command `rexx` (`.JS` is in `PATHEXT`).
Ctrl-C raises HALT as with ooRexx for Windows: a second one while the HALT is
still pending ends the process, Ctrl-Break is ignored, and a SysSleep is not
interrupted.

## Browser status

The generated `rexx.js/rexx.wasm/rexx.data` target `node,web,worker`. A pthread
browser deployment must be served from a cross-origin isolated origin (COOP:
`same-origin`, COEP: `require-corp`). `tests/wasm/http_isolated.py` is a minimal
local server for that.

Exercised in headless Chromium: core Rexx, START/REPLY/.Alarm and concurrent
threads, SysSleep, RxSock and `.StreamSocket` over WebSocket, external data
queue, rxregexp, rxmath, deep recursion (Error 11, at a depth set by the
browser; see the limits below).

## Browser runtime for pages (the target `rexx_web`)

`cmake --build BUILD_DIR --target rexx_web` links the interpreter's objects
again (no recompilation) into `BUILD_DIR/bin-web` for use from a web page:

* modular (`createOoRexx` factory), hosted in a dedicated Web Worker
  (`platform/browser/ooRexx-worker.js`): one fresh interpreter per run, the page never
  blocks, and terminating the worker stops the run and all its threads;
* interactive standard input: `read()` of fd 0 is wrapped
  (`-Wl,--wrap=read`, `common/platform/browser/web-stdin.cpp`) and served on the calling pthread from
  a ring in shared memory that the main runtime thread fills when the page
  sends input (`web-pre.js`); `LINES()`/`CHARS()` see what is buffered;
* standard output and error as raw bytes, so a `CHAROUT` prompt shows before
  the program waits;
* what the interpreter writes is marked for the page: trace lines (an error's
  traceback included) and error messages, wherever `.traceOutput` sends them,
  and whether a read is interactive trace's (`.debugInput`).  `Activity.cpp`
  asks a weak host function, `orxWasmOutputMark()` (`SysWasmHost.hpp`), through
  `OutputMark` (`interpreter/platform/hosted/OutputMarkHosted.hpp`); this
  runtime defines it (`web-stdin.cpp`); the marks live in the shared stdin ring, where
  `web-pre.js` reads them as the bytes are written or the input is requested;
* the portable extension classes, and the Rexx Parser and Highlighter
  (`parser.cls` and its `parser/` directory), preloaded in `/usr/lib/ooRexx`
  (`REXX_PATH`);
* `Atomics.waitAsync` hidden (`web-pre.js`): WebKit sometimes loses its
  wakeups, and Emscripten uses it to tell a thread that work was proxied to
  it (the interpreter's system calls go to the runtime's thread, where MEMFS
  lives), which left ~5-10% of runs hanging; without it Emscripten notifies
  by postMessage;
* `Date.now()` with the resolution of `performance.now()` (`web-pre.js`), so
  that MEMFS stamps files with the interpreter's clock (a file written now no
  longer looks older than the moment it was written at); MEMFS still reads
  file times back in whole milliseconds (its `stat()` goes through a JS Date);
* the memory may grow to 512 MiB (`-sMAXIMUM_MEMORY`;
  the CMake variable `ORX_WASM_WEB_MAX_MEMORY` changes it), not Emscripten's 2 GiB: each
  run creates a shared `WebAssembly.Memory`, and WebKit charges its declared
  maximum against a budget of the page's process (about 6 GiB on iOS), so
  with 2 GiB an iPhone could make only a few runs before new ones failed with
  `RangeError: Out of memory`.  When the memory cannot be created, the run's
  error says so (`ooRexx-worker.js`);
* when a program ends, the runtime does not terminate its pthread workers
  (`web-pre.js`): the page terminates the run's worker a moment later
  (`ooRexx.js`), and that ends them.  Chromium loses the threads of
  workers terminated by a worker that is itself terminated right after: they
  stayed in the page's process with their memory, 2-3 per run, and after ~190
  runs in one page no new run could get its memory;
* `.RexxInfo~libraryPath` is `/usr/lib/ooRexx/`, the directory of the
  preloaded classes; `.RexxInfo~executable` is .nil: the executable
  (`rexx.wasm`, `rexx.js`) was loaded from a URL, or the browser's cache,
  not from the program's file system, so there is no File to give for it.

The page API is `web/ooRexx.js`:

```js
const rexx = await ooRexx.load();       // compiles rexx.wasm, fetches rexx.data once
const run = rexx.run({ args: ['prog.rex'], files: {'/home/rexx/prog.rex': src},
                       onOut, onErr, onInput });
run.write('line\n'); run.close();       // interactive stdin; or stdin: '...' up front
run.stop();
const { rc, files, stopped, ms } = await run.done;
// onOut(text, kind), onErr(text, kind): kind is 'trace', 'error' (an error
// message) or 'plain'; onInput({debug}): debug when .debugInput is reading
```

Without `onOut` or `onErr`, that stream's lines go to the JavaScript console.
What comes from Rexx can be marked as BSF4ooRexx marks it for Rexx run from
Java (option `prefixes`): every line written starts with `REXXout>`,
`REXXerr>` or `REXXtrc>` (trace output), and `REXXin?>` (`REXXdbgIn?>` for
interactive trace) is written when the program waits for input.  It is on for
the streams that go to the console, off for those the page receives, and
`prefixes: true / false / {out, err, trace, input, debugInput}` turns it on,
off, or changes the strings.

`tests/wasm/web-api.html` is a minimal page over it. The page must be cross-origin
isolated (see above).  `tests/wasm/web-api.py BIN_WEB` runs assertions over the
API in headless Chromium (Python Playwright): output, interactive and fixed
stdin, EOF, stop, threads, files in and out, extension classes, rexxtry,
trace and error marks, debug input, JDOR.

### Drawing: `ADDRESS JDOR`

The browser build has no processes, but it has a drawing command environment:
JDOR ("Java Drawing for ooRexx", Rony G. Flatscher), the command handler of
BSF4ooRexx850 that turns Java2D into commands, ported to the HTML canvas.

```rexx
address jdor
newImage 300 200; color red; moveTo 10 10; fillRect 100 50; winShow
::requires "jdor.cls"               -- set up the JDOR environment
```

* Requiring `jdor.cls` sets up the JDOR environment (an image and its
  window) for the whole interpreter instance; `address jdor` selects it, in
  each routine, as for any environment.  `call addJdorHandler "NAME"` sets
  up another one (its own image and window), or gives JDOR a fresh one.
  A handler is stacked on what the name has, as `.CommandHandler~register`
  stacks (over a handler written in Rexx, or another JDOR handler), and
  `.CommandHandler~deregister(name)` uncovers what was below.
* The commands, aliases, results (RC), canonical output (`ADDRESS ... WITH
  OUTPUT`), command input (`WITH INPUT`), error/failure conditions and return
  codes follow the Java handler (`JavaDrawingHandler.java`, 100.20230718,
  BSF4ooRexx850 r1125) with the corrections its author accepted in October
  2026: `shape NAME arc x y width height` (as `Arc2D.setArc`), an unknown
  font is ERROR -13 and a failing `saveImage` ERROR -16, `clip` and
  `pathWindingRule` return the previous value, only `transform RESET` in
  full resets, and a shape or transform argument may be a Rexx variable
  wherever a name is taken, with the same messages.  JDOR's documentation
  (`jdor_doc.html` in BSF4ooRexx) applies.  Objects
  that commands return (colors, fonts, images, shapes...) are `JdorObject`s
  that say what they are, not Java objects: `a JDOR Image (#99)`, `toString`
  `JDOR Image #99: 500x500, type 2 (ARGB), an OffscreenCanvas`, `kind`
  `Image`; getters like `rc~width` work, and so do the methods that read the
  object when they are called, as the Java ones of the same names: an
  Image's `getRGB(x, y)` (its current pixel, a signed ARGB integer), a
  Stroke's `getDashArray`, an Area's `isRectangular` and `isEmpty`, a
  Polygon's `npoints`, a PathIterator's `isDone` and `getWindingRule`.  They
  can be passed back by variable name, also to another handler.  Where the Java handler throws a
  Java exception, the ERROR condition's description reads `JDOR (web): ...`;
  an unexpected exception (not one the Java handler throws: a bug of the
  port, or a failure of the browser) is SYNTAX 98.900, as any JavaScript
  exception in Rexx, with the thrown object and its stack.
* Programs written for BSF4ooRexx also run unchanged: `web/BSF.CLS` (also
  `bsf.cls`; not the Java bridge, there is no Java here) provides
  `.bsf~new("org.oorexx.handlers.jdor.JavaDrawingHandler")`,
  `bsf.importClass` of it, `BsfCommandHandler "add"`, `bsf.createJavaArrayOf`,
  a few `.java.lang.System~getProperty` values and `pp()`.
* `render aliasOff`: a canvas always antialiases the edges of paths, so a
  shape is drawn into a mask, each pixel at least half covered is taken
  whole (as Java, without antialiasing, takes the pixels whose centres are
  inside) and the paint goes through the mask: no partly painted pixels,
  lines of 1 pixel on whole pixels.
* Implementation: `web-jdor.cpp` is the package `jdor` (routines
  `JdorNewHandler`, `JdorAddEnvironment`, `JdorSetup`, `JdorObjectCall`; a redirecting command
  handler stacked at run time with `StackCommandEnvironment`, ooRexx r13297), found by
  `PackageManager` through a weak hook, `orx_wasm_extra_packages()`, that
  only this build defines.  Each command is passed synchronously
  (`emscripten_proxy_sync_with_ctx`) to the main runtime thread, the worker
  that hosts the run and never blocks: `web-jdor.js` (a `--pre-js`) draws on
  `OffscreenCanvas`es there, possibly finishing later (decoding and encoding
  images are asynchronous), and asks the C++ side for Rexx variables it needs
  (nicknames resolved through variables, `assignRC`, `getState`); a method
  of a `JdorObject` that reads the object (`getRGB`) is passed the same way,
  after the commands before it.  Sleeping
  happens on the interpreter thread.  At most once per animation frame each
  visible window's image goes to the page as an `ImageBitmap`
  (`onJdor` in `ooRexx.js`; the page decides how to show windows).  Areas
  (constructive area geometry) use polygon-clipping (MIT), loaded on first
  use.
* Not available: printing and the clipboard depend on the page
  (`onJdor` 'print' / 'clipboard'); `clipboardGet`; real system fonts (Java's
  logical fonts map to CSS families, as on Windows); XOR mode is
  approximated; text antialiasing cannot be turned off.

## The test suite's API groups (the targets `rexx_node_test`, `rexx_web_test`)

The API test groups of the ooRexx test suite (`API/classic`, `API/oo`) load
the native libraries of `testbinaries/` (`orxfunction`, `orxmethod`,
`orxclassic`, `orxclassic1`, `orxexits`, `orxinvocation`), and two of them
run `rexxinstance` and `detach_root_terminate` as commands.  There is no
`dlopen` in WebAssembly, so on the WebAssembly platforms
`testbinaries/CMakeLists.txt` builds those libraries for linking in
(`testbinaries/platform/hosted/`), and two targets link them into test
builds, for testing only (built only when asked for, never installed):

```sh
cmake --build BUILD_DIR --target rexx_node_test rexx_web_test
```

`BUILD_DIR/bin-node-test` is `bin-node` with the libraries, and with
`rexxinstance` and `detach_root_terminate` as more tools of `rexx.wasm`,
as `rexxc` is (with launchers); `BUILD_DIR/bin-web-test` is `bin-web` with
the libraries.

The libraries are described by a table, `orx_wasm_static_libraries()`, that
`SysLibrary` looks up before `dlopen`/`dlsym` (a weak symbol: absent in the
standard builds), so `::METHOD ... EXTERNAL "LIBRARY orxmethod ..."`,
`RxFuncAdd(..., 'orxclassic1', ...)` and `RexxRegister*Dll(...)` find them
unchanged.  The libraries define some of the same names (`RexxGetPackage`,
the `TestXxx` functions of both `orxfunction` and `orxmethod`): each is
compiled once as it is, `StaticTables.cmake` lists with `nm` what each
defines and writes a wrapper per source that gives the shared names a
prefix per library, with the table of the source's entry points, and the
wrappers are compiled.  Run the groups from the test suite's directory:

```sh
BUILD_DIR/bin-node-test/rexx testOORexx.rex -R ooRexx/API
```

## JavaScript objects: `.js`, `.JSObject` (both builds)

`js.cls` lets Rexx use JavaScript objects with ordinary messages, in the
browser build and in the Node command-line build:

```rexx
say .js~Math~max(3, 7)                       -- 7
m = .js~Map~new; m~set("a", 1); say m~size   -- 1
resp = .js~fetch("data.json")~await          -- a Promise, waited for
fs = .js~require("node:fs")                  -- Node: require, npm modules
::requires "js.cls"
```

* `.js` is `globalThis` of the realm: the Web Worker that hosts the run in
  the browser (fetch, IndexedDB, WebSocket, timers; no DOM), Node's main
  thread under Node (`.js~require(name)` from the current directory,
  `.js~import(name)`).  In the browser `.js~page` is the page's `window`,
  with the DOM (`doc = .js~page~document; p = doc~createElement("p")`);
  objects of the two realms do not mix (an argument must belong to the
  realm of the object that gets the message).  Every object, function, array or Promise is a
  `.JSObject`, by reference; strings, numbers, booleans (1/0) and bigints
  come back as Rexx strings, null as .nil, undefined as `.js~undefined`
  (a single object; a property that does not exist reads as it, and
  `~js.hasProperty` tells the two apart).
  A number's text is what ooRexx writes for `x + 0` under `NUMERIC DIGITS
  17`, on the shortest digits (`1E+17`, `0.0000001`, `1E-35`; no `.0`),
  `-0` is kept, and NaN and the infinities are `nan`, `+infinity` and
  `-infinity`; `.js~num` reads them back (and `NaN`, `Infinity`,
  `-Infinity`).  A Rexx number that does not fit a JavaScript number
  (`1E+999`, `1E-999`) is an error for `.js~num` and `.js~box`, not an
  infinity or a zero: a RangeError, SYNTAX 98.900 in Rexx.
* ooRexx uppercases message names, so they are resolved case-insensitively
  along the prototype chain (cached per object; of two matches the one
  starting in lowercase wins, `window.document` over `window.Document`,
  else it is an error).  `o~name` gets a property, calling it (with this = o) if it is a
  function, except constructors (Capitalized, with a prototype:
  `.js~Map~new`); `o~name(args)` calls a method; `o~name = v` sets an
  existing property.  Exact: `o["name"]`, `o["name"] = v`,
  `o~js.getStrict("name")`, `o~js.setStrict("name", v)` (also on arrays),
  `o~js.invokeStrict("name", args...)`; a function is called with
  JavaScript's own `f~call(this, args...)`.
  `o[i]` and `o[i] = v` on an array or typed array count **from 1**, as a
  Rexx Array and BSF4ooRexx's Java arrays (`o[1]` is JavaScript's `o[0]`;
  0 is an error; past the end an array grows, reading `.js~undefined` and a
  write appending, but a typed array cannot, and reading or writing there
  is an error that names its positions); a list (NodeList, HTMLCollection) keeps JavaScript's
  `o[0]`, and JavaScript's methods keep their own (`o~slice(1)`).  An array
  or typed array also answers `items` (the slots present), `size` and
  `dimension(1)` (its length), `dimension` (1), `dimensions` and
  `hasIndex(i)`, as a Rexx Array.  Also
  `o~new(...)`, `o~await`, and the bridge's own methods, which start with
  `js.` (as BSF4ooRexx's start with `bsf.`), so as not to hide JavaScript's:
  `o~js.typeOf`, `o~js.className`, `o~js.instanceOf(c)`,
  `o~js.hasProperty(n)`, `o~js.propertyNames`, `o~makeArray` (`DO x OVER o`: an
  iterable's values, as `for...of`, so a Map's `[key, value]` pairs; an error
  for anything else), `o~supplier` (`DO WITH INDEX i ITEM v OVER o`: a Map's
  keys and values, an array's 1..n and items (as `o[i]`), a list's 0..n-1
  (as its `o[i]`), another iterable's 1..n and values, other objects' own
  properties), `o~js.byteString`.  Rexx's own Object methods (send, start, copy, ...)
  are not passed on: `o~js.invokeStrict("send", x)`.
* Booleans: a `.LogicalWrapper` (ooRexx's `logicalwrapper.cls`, which
  js.cls requires; any subclass, so json.cls's `.JSONBoolean` and yaml.cls's
  `.YamlBoolean` too) goes to JavaScript as a boolean, and a JavaScript
  boolean comes back as `.LogicalWrapper~true` or `.LogicalWrapper~false`,
  which are "1" and "0" for Rexx.  `.js~bool(x)` is `.LogicalWrapper~of(x)`
  (x a Rexx logical value), `.js~true` and `.js~false` are
  `.LogicalWrapper~true` and `.LogicalWrapper~false`.
* Rexx strings always go as strings; `.js~num(x)`, `.js~bigint(x)`,
  `.js~bytes(x)` (a Uint8Array), `.js~undefined` force a type; so does `.js~box(type, x)` with the type
  indicators of BSF4ooRexx's `box()` (`BOolean`, `BYte`, `Char`, `Double`,
  `Float`, `Int`, `Long`, `Object`, `SHort`, `STring`, and JavaScript's
  `Number` and `BIgint`; caseless, shortened down to their capitals: `"bo"`
  is `"Boolean"`; whole numbers checked against Java's ranges, `Long` within
  JavaScript's safe integers), and `.js~unbox(o)` gives the Rexx value back
  (also of a JavaScript `Number`, `String`, `Boolean` or `BigInt` object).
  An Array goes as an array, a Directory or StringTable as a plain object
  (copies), .nil as null.  An Array keeps its size (an empty slot is
  undefined), and a multi-dimensional Array goes as arrays nested by
  dimension, the first outermost: `m[i, j]` is `a[i-1][j-1]`.  A copy keeps
  the structure: an Array that contains itself is an array that contains
  itself, and one that appears twice in a value is one array (Directories
  and StringTables too); each value sent is copied on its own, and copies
  nested more than 1000 deep are an error (a RangeError).  Subclasses of
  Array, Directory and StringTable are copied too, read with `SUPPLIER`, as
  `DO WITH ... OVER` sees them (and `DIMENSIONS`, an Array's shape): what a
  subclass only computes, in `UNKNOWN`, is not copied; keys go as stored
  (`d~name` stores `NAME`, `d["name"]` keeps the case).  `.js~ref(x)` sends
  any Rexx object by reference, as a RexxProxy: the way to share an Array,
  Directory or StringTable with JavaScript.
* Strings are text: a Rexx string must be UTF-8 and a JavaScript string
  well-formed (no lone surrogate), else SYNTAX 23.900, an invalid data
  string (nothing becomes U+FFFD); binary data goes as `.js~bytes(x)`.
* A JavaScript exception (or a rejected Promise under `~await`) is SYNTAX
  98.900 "JavaScript error: TypeError: ..."; `condition("O")~additional` is
  [1] that message, [2] what was thrown, [3] its stack (when it has one).
  A Rexx condition in JavaScript is a `RexxError` with the condition's
  fields (`condition`, `code`, `rc`, `errorText`, `program`, `line`,
  `traceback`, `description`, and `thrown`, true for one thrown with
  THROW); a JavaScript exception that went through Rexx and back is
  its `cause`, and a condition of Rexx that JavaScript lets through, a
  SYNTAX or a thrown one, comes back to Rexx as itself (the condition, by
  reference, in the `RexxError`; a reply `J`). JavaScript throws a Rexx
  condition with `throw RexxError.throwing(condition, rc, description,
  additional)`, THROW's arguments in its order (in place of `rc`, an
  object naming them): the native method or routine that made the request
  throws it with the `Throw()` API (a reply `t`), and a thrown condition
  that comes back is thrown again with `ThrowObject()`, so it needs ooRexx
  r13554 or later.
* Several Rexx threads may use it at once; each `~await` blocks only its
  own thread.
* **Browser: off unless the page grants it**, realm by realm:
  `ooRexx.run({..., js: {worker: true, page: true}})`.  A granted program
  can do everything JavaScript can there: in the worker, fetch with the
  site's cookies and its IndexedDB; in the page, the DOM and whatever the
  page's own scripts can.  Grant it to code you trust as you trust your own
  scripts (the playground does: users run their own code).  Under Node it is
  always on.
* Handlers: `.js~handler(obj, "MSG" [, options])` is a function for
  JavaScript (one per handler and realm, so `removeEventListener` works)
  that sends `MSG` to `obj` with the call's arguments.  In the worker's realm
  and under Node it is synchronous, as `.net~handler`: called while a Rexx
  thread waits for JavaScript (`a~sort(.js~handler(self, "COMPARE"))`,
  `forEach`, `map`, `dispatchEvent`), the method runs on that thread and
  JavaScript gets its result (a condition is thrown as a `RexxError`);
  meanwhile that thread cannot wait for JavaScript (`~await`, the page:
  errors), but may use the RexxAPI (queues, external functions), as may
  the other threads.  Called by JavaScript on its own (a timer, a Node server, a
  Promise settling), the method runs at once on a thread of its own (one
  call at a time, attached to the interpreter for the call), may wait for
  JavaScript, and JavaScript gets undefined: the realm's thread cannot wait
  for it, since what finishes later (sockets, the page) needs that thread's
  event loop.  A condition JavaScript does not
  pass on (there, or in an event listener) is written on the standard error.
* Queued handlers: with option `queued`, and always in the page (whose
  thread may not block), the function queues the call and returns undefined
  at once, and a Rexx thread takes the calls: `.js~runEventLoop` (sends each
  until `.js~stopEventLoop`) or `ev = .js~nextEvent([seconds])` +
  `ev~dispatch`.  The browser has finished the dispatch by the time Rexx
  sees it (`event~currentTarget` is .nil, `event~target` is fine), so what
  must happen during it is an option: `.js~handler(obj, msg,
  "preventDefault stopPropagation stopImmediatePropagation")` (for
  synchronous handlers too); option `latest` keeps at most one event of the
  handler waiting, the newest (mousemove, scroll, resize), and `max n` at
  most n, dropping the oldest (`max 0` is an error; given both, `latest`
  wins); both imply `queued`.  Each event goes to one waiting thread; an
  error in a handler ends `runEventLoop` as any error.  A handler stays alive
  from its first trip to JavaScript until JavaScript collects its function
  (its events still waiting are taken first), `handler~release` (they are
  dropped) or the end of the run; in the browser its
  functions do nothing once the run is over.  Under Node the program's end
  is the process's end, even with a server listening or a timer pending.
* Rexx objects in JavaScript: any Rexx object that is not converted (a
  string or number, an Array, a Directory, a StringTable) goes by reference,
  as a `RexxProxy` (`js-realm.js`): `o.name(args)` sends `NAME`, and
  BSF4ooRexx's `sendMessage(name, [args])`, `sendMessage0`..`5`,
  `sendMessageScope(name, scope, [args])`; `String(o)` is its string when it
  came over.  Calls run as a synchronous handler's; in the page, which
  cannot wait, a call is queued as an event (`C` "call id" + the call) and
  gives a Promise: the Rexx thread taking events runs it (`JsNextEvent`), and
  so does a Rexx thread waiting for JavaScript, for the calls that come
  meanwhile; the answer goes back to the page (`Module.jsCallReply`) and
  settles the Promise (a condition: a `RexxError`; at the end of the run,
  rejected).  One proxy per Rexx object while JavaScript holds it;
  the object is pinned in `web-js.cpp`, counted each time it goes, and
  JavaScript gives the counts back when it collects the proxy
  (`FinalizationRegistry`, an event `Z`).  Tests: `tests/js-proxy.rex` (28),
  and the release under Node (`--expose-gc`) in `qualify-node-cli.sh`.
* Rexx classes extending JavaScript classes: `.js~extend(.MyClass, base
  [, names...])`, once per class (its `ACTIVATE` class method is the natural
  place), with `MyClass` a subclass of `JSObject` and `base` a JavaScript
  class (a `.JSObject`) or its name as a script sees it (`"Car"`, also for a
  `class Car {}` at a script's top level).  As `.net~extend` in ooRexx/.NET:
  it makes a JavaScript class extending `base`, named as the Rexx class, and
  answers it.  Every method, getter (`NAME`) and setter (`"NAME="`) of
  `base`'s prototype chain whose name matches, case-insensitively, a public
  method of `MyClass` (or of its superclasses below `JSObject`; not `INIT`,
  `UNINIT`, `UNKNOWN`) is overridden: JavaScript calls the Rexx method, as a
  synchronous handler (on the waiting Rexx thread, or on a thread of its own
  without waiting).  `names` are exact JavaScript names the base does not
  have, added as methods (`connectedCallback`).  `.MyClass~new(args...)`
  makes the JavaScript object with `new` and `args` (`MyClass`'s `INIT`
  calls `self~init:super(args...)`); a base constructor that calls an
  override reaches the Rexx method, and `self` can already be used there.
  `self~name:super(args)` is the base's member (the methods of a mixin
  class, private, which the class inherits).  The instance comes back from
  JavaScript as the Rexx object itself.  The pair (the Rexx object and its
  JavaScript object) lives while Rexx holds the one or JavaScript the other,
  and the two collectors release it: while Rexx holds it, the Rexx object
  holds its JavaScript object; when Rexx no longer does (a sentinel's
  `UNINIT`, `.JSPeerSentinel`), the bridge holds the Rexx object and
  JavaScript holds its object only weakly, until it collects it (the class's
  `UNINIT` runs then, once) or hands it to Rexx again (`web-js.cpp`,
  *Classes*).  For instances JavaScript makes itself, the base's members run.
  Only where JavaScript can wait for Rexx: the worker's realm and Node, not
  the page.  Tests: `tests/js-extend.rex` (31), `tests/js-extend-gc.rex` (9,
  Node with `--expose-gc`).
* Rexx from the page (browser): `rexx.start(opts)` (`ooRexx.js`, the options
  of `run()`) is a Promise of a session, a run of `.js~session` (`js.cls`),
  which hands the page a `.JSSession` (operation 17, `SESSION`) and takes
  events for good.  The session has what `run()` returns and `eval(source,
  ...args)` (a routine: `USE ARG`, `RETURN`), `routine(name, source)`,
  `loadPackage(name [, source])`, each a Promise; what they make sees
  `js.cls` and the public classes and routines made before (a parent
  package they are added to).  `<script type="text/rexx">` (inline or
  `src`): `ooRexx.js` starts a session for the page's scripts (both realms
  granted, output to the console) and runs them in order, each as a
  routine; `ooRexx.scripts` is a Promise of it.  With `rexx-debug=1` in the
  page's address, `ooRexx.js` first loads `ooRexx-debugger.js` from its own
  directory, a debugger that is not part of ooRexx (`ooRexx.debugger`:
  `prepare`, `attach`, `instrument`; see `web/ooRexx.js`).  Tests:
  `tests/web-api.py` (session eval, session page, rexx scripts with
  `tests/web-scripts.html`, the debugger hook with `tests/web-debugger.js`).
* Command environments written in JavaScript: a `.JSCommandHandler` (in
  `web/js.cls`) is one of the interpreter's `.CommandHandler`s (RFE #882),
  registered as any other: `.CommandHandler~register(name,
  .JSCommandHandler~new(fn))`, `~deregister(name)`, stacked, with
  `handlers`, `handler` and the core's errors.  `ADDRESS name` calls
  `fn(command, ctx)`, a function of any realm, on the Rexx thread that issued
  the command; its result is RC (a Promise is waited for), `ctx` the
  command's `.CommandContext` as a `RexxProxy`, with the core's names (its
  tests answer booleans; in the page its calls give Promises).  A JavaScript
  exception is SYNTAX 98.900 where the command was issued; a condition of
  Rexx let through is raised as itself.  From the page: a session's
  `addCommandEnvironment(name, fn)` and `removeCommandEnvironment(name)`
  (`register` and `deregister`, answering what they answer), and
  `start({commandEnvironments})`.  Tests: `tests/js-commands.rex` (54), and
  `web-api.py` (js commands page, session commands).
* Implementation: `web-js.cpp` is the package `js` (`.JSObject`'s methods
  are native, so errors point at the caller's line); each operation is
  passed synchronously to the main runtime thread, where `js-bridge.js` (a
  `--pre-js`) keeps a handle table per realm (one id per object, so `==` is
  identity; counted, released when the `.JSObject` is garbage collected),
  resolves names, converts values and may finish later (`~await`).  The
  realm itself is `js-realm.js`, the same code in the worker, Node and the
  page; `js-bridge.js` dispatches: requests for the page realm go to the page
  by `postMessage` (`ooRexx.js` loads `js-realm.js` there on first use and
  answers), and the interpreter's call is finished when the answer comes
  back (about 0.3 ms a round trip in Chromium).  Requests reach the main
  runtime thread through a queue of the bridge, taken in a microtask, not
  through Emscripten's proxying queue, which is not reentrant: while that
  thread waits for a synchronous handler it keeps taking both (the pthreads'
  system calls go through Emscripten's).  A synchronous handler's call costs
  about 0.1 ms; a queued handler's function hands its event to `js_event`
  (from the page by `postMessage`), which queues it for `.js~nextEvent`.

## Known limitations / deliberate non-claims

* RexxUtil: what differs from native ooRexx, function by function, is in
  [`rexxutil.md`](rexxutil.md).
* WebSocket transport (browser, and the MEMFS build under Node): listening
  sockets are not supported (the client-only `ws` shim makes `listen()` fail
  with EOPNOTSUPP under Node); native TCP servers need a WebSocket-facing
  endpoint/proxy; a real WebSocket server can be addressed directly.
* UDP/datagram semantics are qualified only in the Node command-line build.
* Browser: ADDRESS commands requiring an OS child process fail closed (RC 127);
  ADDRESS JDOR draws (see above).
* `.JSObject` is in the browser build and the Node command-line build, not
  in the MEMFS runtime of the CMake build (`bin/`).
* Maximum recursion depth is set by the JS engine's native stack (internal
  CALL / internal function calls / method calls): Node about 7,100 / 5,400 /
  4,000; browser workers about 900 / 700 / 500 in Chromium, 1,300 / 900 / 700
  in Firefox, 5,100 / 3,500 / 2,800 in WebKit.
* Pthreads + growable memory carries an Emscripten performance warning; it is a
  correctness-first development setting, not a final performance profile.

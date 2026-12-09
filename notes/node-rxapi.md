# RexxAPI shared between Node processes: the WASM rxapi daemon

*Written 04/10/2026; describes what is in ooRexx trunk since r13914
(09/12/2026; until then patch 0001 of the series,
`patches/0001-wasm-node-rxapi-daemon.patch`; 0003 until 01/11/2026, then
0004 until 09/12/2026, then 0003 until r13890, 0002 until r13892).*

Only `__EMSCRIPTEN__` code paths change.

## Problem

With the base runtime (the generic layer, in trunk since r13881, and Emscripten's, since r13890) every WASM process has its own API server
linked in (`SysLoopbackConnection`). Native ooRexx processes share queues,
registrations and the macrospace through the rxapi daemon, and a child
process finds its parent's session queue through `RXQUEUESESSION`, which is a
*server handle*. With one server per process, `cmd | rxqueue`, `rexx` children
reading the parent's queue, external subcom registrations (rxsubcom) and the
macrospace seen by another interpreter could not work.

## Design: the native model, with a Node transport

- **Daemon** = the same `rexx.js`, started as `node rexx.js --orx-wasm-rxapi`
  (dispatched in `rexx.cpp`, `orxWasmRxapiMain()` in
  `rexxapi/common/platform/node/SysNodeConnection.cpp`). It runs the
  unchanged `APIServer` (`initServer` + `listenForConnections`, one
  `APIServerThread` per connection), exactly like native rxapi's `main`.
- **Transport**: Unix domain socket `<dir>/.ooRexx-5.3.0-wasm-<user>.service`
  (dir = XDG_RUNTIME_DIR, else TMPDIR, else /tmp, as native; the `-wasm` part
  keeps it apart from a native rxapi — handles are 32-bit pointers of the
  daemon's memory). Computed in JS from the host environment, so the MEMFS
  and NODERAWFS builds use the same daemon.
- **Blocking I/O from pthreads**: Node's `net` is asynchronous and needs an
  event loop. The sockets live on an **I/O thread** of their own: a detached
  pthread that calls `emscripten_exit_with_live_runtime()` and so stays in its
  worker's event loop (see "The I/O thread" below). The node socket objects
  are only ever touched there. Connect, listen, accept and close are proxied
  to it with `emscripten_proxy_sync_with_ctx()`; the JS side completes the
  operation from socket events and calls `orxNetFinish(ctx)`, releasing the
  blocked thread. Reads and writes avoid the proxy (see "Fast path" below).
  `read()` blocks like `recv()`, and a blocking PULL in the daemon only
  blocks its connection's thread. On the JS main thread (exit-time
  destructor) nothing is done: the process's end closes the sockets.
- **Client** (`SysLocalAPIManager`): under Node, `newClientConnection()`
  connects to the daemon; if that fails, the normal
  `establishServerConnection()` logic calls `startServerProcess()`, which now
  spawns the daemon detached (`child_process.spawn(process.execPath,
  [scriptDirectory + 'rexx.js', '--orx-wasm-rxapi'], {detached, stdio
  ignore, cwd '/'})` + `unref`) and retries (500 × 10 ms in WASM, 200
  natively). Cold start including the daemon: ~0.7 s; warm: as before.
- **Single daemon**: the daemon first probes the socket (someone answering →
  exit 0), then takes `<service>.lock` (O_EXCL, holding its pid). A lock is
  stale if its pid is dead, **a zombie** (kill(pid, 0) succeeds on zombies:
  in containers whose pid 1 reaps late, this first made every new daemon
  retire), or older than 10 s with nobody listening. Socket mode 0600.
- **Lifetime**: the daemon stays resident, like native rxapi; there is no
  idle exit. It does exit if its socket file disappears or is replaced
  (checked every 30 s), instead of lingering unreachable (with
  `process.kill(process.pid, 'SIGTERM')`: on the I/O thread,
  `process.exit()` would end only that worker).
- **Fallbacks** to the in-process server (unshared): browser (no
  `process`/`require`), `ORX_WASM_RXAPI=inprocess`, daemon cannot be
  launched, or not reachable after the retries.
- **`getpid()`**: Emscripten returns the constant 42 (getppid 41). The server
  keys sessions by pid, so all WASM processes would have been one session.
  `__syscall_getpid`/`__syscall_getppid` (weak in libc) are overridden in
  `SysProcess.cpp` with `process.pid`/`process.ppid` under Node. Also makes
  `SysQueryProcess('PID')` real.
- **rxqueue / rxsubcom** are multi-call tools in rexx.wasm like rexxc
  (`rxqueue-main.cpp`, `rxsubcom-main.cpp` in
  `utilities/rexx/platform/hosted/`, launchers written by
  `wasm/build-node.sh`, now the target `rexx_node`). `rexx.cpp` dispatches `--orx-wasm-<tool>`.
- **Debugging**: `ORX_WASM_RXAPI_DEBUG=1` traces connect/listen/start/
  fallback to stderr; the daemon started in that mode appends its trace to
  `$TMPDIR/orx-wasm-rxapi-debug.log`.

## The I/O thread

Until 13/10/2026 the sockets lived on the JS main thread, which looked idle
(PROXY_TO_PTHREAD). It is not always: when JavaScript calls a Rexx method
synchronously (a `.JSObject` handler used as a `sort` comparator, an
override of `.js~extend`), the main thread waits in `js_sync_call` for the
Rexx thread, and its event loop does not run. The daemon's replies, which
arrive as `data` events, then never came:

- the handler itself used the RexxAPI (a queue, or any external function:
  their lookup asks the daemon for a macrospace function first): a hang,
  every time;
- another Rexx thread waited for the daemon holding the interpreter's kernel
  lock (`RexxQueryMacro` in `RexxActivation::callMacroSpaceFunction` and
  `PackageManager::loadRequires`; an ooRexx inconsistency, native too: there
  every thread stops while rxapi answers), so the handler waited for the
  lock: a hang, now and then (a stress test of `.js~extend` with four
  threads, in its stop phase, when the main thread first called `SysSleep`).

Found with the stacks of every thread at the hang: the Node inspector's
`NodeWorker` domain attaches to the pthreads' workers and `Debugger.pause`
interrupts even a thread blocked in `Atomics.wait`; a link with
`--profiling-funcs` gives the wasm function names.

The I/O thread fixes both, whatever the main thread does. Starting a pthread
takes the main thread (a worker posts `spawnThread` to it), so it is started
while that thread is free: by `orxNetIoStart()`, at the first RexxAPI
operation and, before that, at the JavaScript bridge's first request (which
cannot come from a handler). If it cannot be started, the sockets stay on the
main thread, as before. Per-call costs are unchanged (queue/pull/queued/
SysSleep about 70–150 µs each, before and after).

## Fast path for reads and writes

A first version proxied every `ApiConnection` operation, reads and writes
included, to the JS main thread (now: to the I/O thread). That costs a postMessage wakeup per
operation, and a request/reply needs at least four (client write + read,
daemon read + write): ~0.45 ms per API call. The current design:

- **Writes** go straight from the calling pthread: connect/accept report
  the socket's host fd (`sock._handle.fd`) and `write()` calls
  `fs.writeSync(fd, ...)` in an EM_JS on that thread (EAGAIN → 0.2 ms nap and
  retry). The I/O thread only ever reads the socket, so nothing interleaves.
- **Reads** use a per-connection receive ring (`NodeRing`, 64 KiB, allocated
  by C and handed over in the connect/accept operation): the I/O thread's
  `data` handler copies into it (single producer), bumps `seq` and
  `Atomics.notify`s; `read()` (single consumer) copies out without any proxy
  and sleeps with `emscripten_futex_wait(&seq)` when empty. If the ring is
  full the rest stays in JS (`PENDING`) and the reader asks for a refill
  (`OP_PUMP`, the only proxied data operation, large messages only).
  `CLOSED` = end of file. Data buffered before accept is pumped on attach.

## Pitfall found: EM_JS drops backslashes

The zombie test was first a regex `/^\d+ \(.*\) Z/`; in the generated JS it
became `/^d+ (.*) Z/` — EM_JS bodies lose backslashes. No escapes in EM_JS
code (the zombie check now uses `lastIndexOf(')')`).

## Results

- Parent/child session queue, `cmd | rxqueue` (FIFO, /lifo, named queues),
  named queues persisting across separate invocations: OK.
- 8 threads × 100 QUEUE + 800 PULL: correct (sum 3600) with the daemon.
  With the first, fully proxied transport this took ~0.75 s vs ~0.15 s with
  the in-process server.
- Per-call cost on the development VM (3000-call loops; native rxapi for
  reference), fully proxied → fast path: queue 440 → 175 µs (native 75),
  pull 360 → 135 (native 75), queued 250 → 128 (native 63).
  `seq 1 20000 | rxqueue` + `queued()`: 6.7 s → 3.5 s (native 1.0 s; ~0.5 s
  of it is two Node startups).
- Fast-path checks: messages of 1000 B … 2 MB both ways (ring boundary
  65535/65536/70000 and the PENDING path), 8 threads × 100 QUEUE + 800 PULL
  = 3600, `tests/qualify.sh` 33/33, full suite.
- Suite groups rxQueue, rxsubcom, RexxQueue, Macrospace, QUEUED, RXQUEUE,
  RexxContext, ASSIGNMENT, NUMERIC, rexx_command, rexxc: all ok. Current
  results: `results/suite-wasm-r13263-series.csv`.
- Browser probes unchanged (in-process server).

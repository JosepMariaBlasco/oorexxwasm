# The official test suite on r13807 (test/trunk r13810, the series on trunk r13807)

4 December 2026. Native run locally (Ubuntu 24.04, x86_64, `TZ=Europe/Madrid`,
an ordinary user), as for r13704
([`suite-platforms-r13682-series.md`](suite-platforms-r13682-series.md)); Node,
Chromium, Firefox, WebKit and Windows (Node on windows-latest) in GitHub
Actions (`suite.yml`).

r13807 is the newest main revision with SourceForge's builds. Since r13704:
bug #2203 (no user-defined `.900` subcodes in what ships with ooRexx: the
`Throw()` API, condition objects and `RaiseCondition()`, the command handlers
of RFE #882, `.LogicalWrapper`, the Rexx Parser, RexxUtil, RxSock and
ooSockets have messages of their own); ooSockets (RFE #889,
`extensions/sockets`, `liboosockets.so`); RxSock's class fixes (r13738:
`StreamSocket~lineOut` returns 0 when the line was written); DateParser
fixes (#2195, #2196); #2197–#2202; `datetime.cls` `setStartOfWeek`; error
48.002.

The series moves by offsets, except: 0001 keeps `liboosockets.so` out of
every WebAssembly build (it uses the host's sockets and loads OpenSSL); the
tests of 0002, 0008 and 0013 expect #2203's error numbers; 0005 fixes two
differences of Emscripten's Node socket backend from the kernel (`close()`
now sends what was written before it; `recv()` returns all the data there
is, up to the length asked).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 440 | 436 | 26,282 | 4 | 0 |
| Node | 440 | 425 | 25,982 | 7 | 10 |
| Chromium | 440 | 375 | 25,974 | 192 | 191 |
| Firefox | 440 | 375 | 25,974 | 192 | 191 |
| WebKit | 440 | 375 | 25,974 | 188 | 191 |
| Windows (Node) | 440 | 412 | 25,982 | 47 | 11 |

Compared with r13704 (`tests/suite-check.py`, `results/suite-*-r13682-series.csv`;
Firefox, WebKit and Windows with r13535's): no regressions without a known
cause (`tests/suite-browser/known.tsv`).

- test/trunk r13810 adds eleven groups: `extensions/rxsock/streamSocketClass`
  and ten for ooSockets (`extensions/sockets/*`). All pass natively. ooSockets
  is not built for WebAssembly: each of its groups is one error (its
  `::requires` fails) under Node and in the browsers.
- `streamSocketClass` and `socketClass` need a listening socket, which the
  browsers' WebSocket transport does not have. Under Node they pass, but now
  and then one test fails (`TEST_LINEOUT_AND_CHAROUT_RESULTS`,
  `TEST_SELECT_RETURNS_THE_SOCKETS`): a `recv()` or a `select()` right after
  a `send()` on another connection of the same process answers before the
  data has reached Node's event loop; the kernel has it at once (known.tsv,
  flaky).
- In the browsers `THROW` (12 errors) and `FINALLY` (18 errors) have more
  tests that run `rexx` as a child process (#2197, #2201's trace pauses):
  RC 127, no processes in the browser.
- Firefox and WebKit, against r13535's references: the child-process tests
  added since (`QUALIFY`, `ADDRESS`, `SysMutexSem`, `Object`, `FUNCTION`,
  `METHOD`), as in Chromium.
- Windows, against r13535's: `QUALIFY` and `ADDRESS`'s new tests of "~"
  with HOME unset (#2182) are Unix-only tests (they skip on Windows); on a
  Windows host the port still resolves "~" with USERPROFILE.
- Native: `RexxContext` one failure (`TEST_INTERPRETER_THREAD_INVOCATION`,
  known flaky; three reruns pass). In GitHub Actions the native build hangs
  in `API/oo/METHOD` (in the `Throw()` API's error path, a garbage collection
  that does not end), reproducibly there and never here: under investigation,
  so the native reference is the local run.

# The official test suite on r13843 (test/trunk r13844, the series on trunk r13843)

6 December 2026. All six in GitHub Actions (`suite.yml`, run 47666173503):
native (the same patched tree, Ubuntu), Node, Chromium, Firefox, WebKit,
Windows (Node on windows-latest).

Two things changed since
[`suite-platforms-r13814-series.md`](suite-platforms-r13814-series.md), made
the day before:

- **The platform name.** `PARSE SOURCE` and `.RexxInfo~platform` say `NODE`
  or `BROWSER`, what runs the interpreter, instead of `EMSCRIPTEN`.
- **test/trunk r13844 knows those names** (`.ooRexxUnit.hostedOSes`,
  `.ooRexxUnit.isHosted`): they are hosts, not operating systems, and
  `restrictOS("UNIX")` leaves them out. `SysUnix`, `SysGetMessage`, `tilde`
  and `rxapi` no longer run on the WebAssembly platforms (54 tests; a group
  with no tests counts as passing below); the skips by name they had for
  `EMSCRIPTEN` are gone.

Trunk r13816-r13843 moves the series by offsets only. test/trunk renames
ooSockets' groups `Socket` and `ServerSocket` to `TCPSocket` and
`TCPServerSocket`.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 440 | 438 | 26,316 | 2 | 0 |
| Node | 440 | 427 | 25,930 | 5 | 10 |
| Chromium | 440 | 375 | 25,922 | 192 | 191 |
| Firefox | 440 | 375 | 25,922 | 191 | 191 |
| WebKit | 440 | 375 | 25,922 | 189 | 191 |
| Windows (Node) | 440 | 416 | 25,930 | 39 | 11 |

Compared group by group with the run on r13815 and test/trunk r13814 with
the change to the suite applied (run 47655793037, the same day):
besides the two renamed groups and the tests added upstream (`FORMAT`, the
ooSockets groups natively), only groups known to vary differ: `File` in
Chromium and Firefox (3 or 4 failures), `CALL` in WebKit (`stack`),
`SysSleep` on Windows (`TEST_SLEEP_CONCURRENT`, timing).

Every group that does not pass has its cause in
`tests/suite-browser/known.tsv`:

- Native: `CHAROUT` and `LINEOUT` (`TEST_STDOUT_START`, `TEST_LINE_TRANSIENT`:
  a positioned write to stdout is no error when stdout is a file, as in the
  runner).
- Node: those two, the ten ooSockets groups (not built for WebAssembly: one
  error each) and `File` (flaky).
- The browsers: no processes (49 groups), ooSockets (10), no listening
  sockets (2), and `File`, `RexxInfo` (`.RexxInfo~executable` is .nil),
  `CALL` (stack), `TRACE`.
- Windows: ooSockets (10), processes and `cmd.exe` (9), Windows-host
  differences (`bif/ADDRESS`), `LINEOUT`, `File`, `RexxInfo`, `SysSleep`
  (timing, in this run). `SysUnix` and `rxapi`, which failed there for
  what a Windows host lacks, no longer run.

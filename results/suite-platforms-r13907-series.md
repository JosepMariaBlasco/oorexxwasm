# The official test suite on r13906 (test/trunk r13907, the series on trunk r13906)

9 December 2026. All six in GitHub Actions (`suite.yml`, run 48348634643,
`9eb119f`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13881-series.md`](suite-platforms-r13881-series.md):
Emscripten's build and base runtime (r13889–r13890) and its Node command
line (r13891–r13892) are in trunk, as they were in the series, so the
series is the other ten patches. main/trunk also fixes bugs #2210, #2211,
#2213, #2214 and #2216 (deeply nested expressions: Error 11.1 instead of a
crash, found by this port) and changes ooSockets; test/trunk has their
tests and a new group, `extensions/sockets/UnixSocket`.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 444 | 442 | 26,549 | 2 | 0 |
| Node | 444 | 427 | 25,954 | 5 | 14 |
| Chromium | 444 | 375 | 25,946 | 191 | 207 |
| Firefox | 444 | 375 | 25,946 | 192 | 207 |
| WebKit | 444 | 376 | 25,946 | 186 | 207 |
| Windows (Node) | 444 | 415 | 25,954 | 36 | 15 |

Compared group by group with the run on r13881 (`tests/suite-check.py`):

- native and Node: no regressions; `UnixSocket` passes natively and is not
  built for WebAssembly (one error, as the other ooSockets groups).
- Chromium, Firefox, WebKit: `SPECIAL` (0/3 → 0/11), `CATCH` (3/17 → 3/19)
  and `FINALLY` (0/18 → 0/20) have more errors, all from the new tests,
  which run `rexx` as a child process (RC 127 in a browser): #2216's
  `TEST_1247_*`, #2213's `TEST_TRACE_PAUSE_RAISE_*`, #2214's
  `TEST_RAISE_*_TRACEBACK_*`. In WebKit `CALL` passes (`TEST_STACKSIZE`
  depends on the WebKit of the runner) and `File` has 2 failures (3
  before): both `stack`/`flaky`.
- Windows: `environmentEntries` fails one assertion: `.endOfLine` is
  `'0D0A'x` on a Windows host since trunk r13889 (`orxWasmLineEnd()`), and
  the test expects `'0A'x` on every hosted platform (a question for
  test/trunk). `SysSleep` failed once (`flaky`); `RexxContext` passes (one
  failure before).

Every group that does not pass has its cause in `known.tsv`; the list in
`suite-platforms-r13877-series.md` holds, with the rows above.

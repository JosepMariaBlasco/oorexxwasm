# The official test suite on r13929 (test/trunk r13928, the series on trunk r13929)

10 December 2026. All six in GitHub Actions (`suite.yml`, run 48556660028,
`61a2dc9`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13907-series.md`](suite-platforms-r13907-series.md):
the RexxAPI daemon (r13914), real sockets (r13916), the browser runtime
(r13923) and the test builds (r13929) are in trunk, as they were in the
series, so the series is the other six patches. main/trunk also fixes
`SPECIAL` (r13915), bug #2212 and RAISE SYNTAX's error number and default
ADDITIONAL across a garbage collection (r13920, r13927), and changes
ooSockets; test/trunk has their tests, `DateTime`'s new ones (r13908) and
`environmentEntries`' check for hosted platforms (r13922).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 444 | 442 | 26,566 | 2 | 0 |
| Node | 444 | 427 | 25,969 | 5 | 14 |
| Chromium | 444 | 374 | 25,961 | 192 | 212 |
| Firefox | 444 | 374 | 25,961 | 190 | 212 |
| WebKit | 444 | 374 | 25,961 | 187 | 212 |
| Windows (Node) | 444 | 411 | 25,969 | 39 | 16 |

Compared group by group with the run on r13906 (`tests/suite-check.py`):

- native and Node: no regressions.
- Chromium, Firefox, WebKit, Windows: `DateTime` has one error,
  `TEST_SETSTARTOFWEEK` (test/trunk r13908): `setStartOfWeek('Locale')`
  asks the system with the command `locale first_weekday` (the Windows
  registry only when `PARSE SOURCE` says `WINDOWSNT`), so a browser (no
  commands) and Node on a Windows host (no `locale`) get SYNTAX 48.2;
  Node on Linux passes. A question of where Rexx runs: the host could
  answer it (`Intl.Locale`'s week information in JavaScript).
- WebKit: `CALL` fails (`TEST_STACKSIZE`, the runner's WebKit; `stack`).
- Windows: `environmentEntries` passes (test/trunk r13922); the samples
  `scclient`, `scserver`, `sfclient` and `sfserver` failed to bind their
  port once with the whole suite in parallel and pass alone (run
  48559425472): `flaky`.

The CSVs are the run's artifacts as they came (the four samples as
failing on Windows). Every group that does not pass has its cause in
`known.tsv`.

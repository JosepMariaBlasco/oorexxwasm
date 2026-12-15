# The official test suite on r14074 (test/trunk r14074, the series on trunk r14074)

15 December 2026. All six in GitHub Actions (`suite.yml`), run 49553680920
(`ca8ad99`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14068-series.md`](suite-platforms-r14068-series.md):
main/trunk r14069 (ooSockets), r14072 and r14073 (the WASI and JAVA layers,
oorexxjava's), r14074 (RexxUtil answers what the host does; ours,
[`rexxutil-node-20261215.md`](rexxutil-node-20261215.md)). test/trunk r14070
(ooSockets). The series changes only in line numbers.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 452 | 452 | 26,618 | 0 | 0 |
| Node | 452 | 433 | 25,920 | 0 | 0 |
| Chromium | 452 | 378 | 25,912 | 191 | 206 |
| Firefox | 452 | 378 | 25,912 | 191 | 206 |
| WebKit | 452 | 378 | 25,912 | 187 | 206 |
| Windows (Node) | 452 | 429 | 25,920 | 4 | 0 |

Compared group by group with the run on r14068 (`tests/suite-check.py`):
no regressions on any platform.

- Windows (Node): `class/RexxContext` fails once,
  `TEST_INTERPRETER_THREAD_INVOCATION` (`flaky`: the test reads a value before
  the thread it started has written it; seen before on Chromium and Windows).
- Firefox: `SysSleep` passes this time (`flaky`). WebKit: only the number of
  `class/File`'s flaky failures differs.
- None of what r14074 changes shows here: the suite has no tests for it.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

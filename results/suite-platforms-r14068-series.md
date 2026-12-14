# The official test suite on r14068 (test/trunk r14068, the series on trunk r14068)

14 December 2026. All six in GitHub Actions (`suite.yml`), run 49393268443
(`e878e58`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14049-series.md`](suite-platforms-r14049-series.md):
main/trunk r14050 (#2233), r14051 (#2234), r14052 (a Windows host's file
times before 1970 under Node, `node-times.js`; ours), r14053-r14055
(ooSockets), r14056 (times before 1970 to the microsecond under Node,
every host; ours), r14057 (#2235), r14065 (a Windows host's
case-sensitive directories and the same file under Node; ours),
r14066-r14068 (ooSockets). test/trunk r14059 (long `cmd` commands) and
r14064 (two new groups, `rexxhide` and `rexxpaws`, #2237). The series
byte-identical throughout.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 452 | 452 | 26,617 | 0 | 0 |
| Node | 452 | 433 | 25,920 | 0 | 0 |
| Chromium | 452 | 378 | 25,912 | 191 | 206 |
| Firefox | 452 | 377 | 25,912 | 192 | 206 |
| WebKit | 452 | 378 | 25,912 | 188 | 206 |
| Windows (Node) | 452 | 430 | 25,920 | 3 | 0 |

Compared group by group with the run on r14049 (`tests/suite-check.py`):
no regressions on any platform.

- The two new groups of test/trunk r14064 pass on native, Node and the
  browsers (only Windows runs their tests). Under Node on a Windows host
  each has one failure: `TEST_LONG_ARGUMENT` runs `rexxhide.exe` /
  `rexxpaws.exe`, Windows programs not built for WebAssembly
  (`not-built`).
- Windows (Node): `class/File` from 3 failures to 1. `TEST_FILE_TIMESTAMPS`
  passes (trunk r14052) and so does
  `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY` (trunk r14065); the one left
  is `TEST_FILE_ACCESSED_FRACTIONS`, a microsecond off (`flaky`: libuv
  sets file times on Windows in steps of 1.6 us). `SysSleep` passes this
  time (`flaky`).
- Firefox: `SysSleep` fails once (`TEST_SLEEP_DURATION`, `flaky`: the
  browser's clock). Chromium and WebKit: only the number of `class/File`'s
  flaky failures differs.
- The browsers otherwise fail in the same groups as on r14049.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

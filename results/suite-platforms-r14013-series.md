# The official test suite on r14013 (test/trunk r14013, the series on trunk r14013)

13 December 2026. All six in GitHub Actions (`suite.yml`), run 49113649345
(`f93d4c0`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14004-series.md`](suite-platforms-r14004-series.md):
main/trunk r14009-r14010 add `wasmsystem.cls` (class `WasmSystem`: the
toolchain, the target, the runtime and the host, with their versions;
native side `rxwasmsys`, embedded in every WebAssembly build) and have
`SysVersion()` ask the host first: under Node what native ooRexx says on
that machine (`Linux ...`, `Windows 10.0...`), `BROWSER` in a browser;
r14005-r14008 ooSockets. test/trunk r14011: `RexxInfo` compares
`SysVersion()` with `.RexxInfo~platform` only when the platform is not
hosted (under Node on Windows `SysVersion()` now says `Windows`);
r14005-r14008 ooSockets' tests.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 448 | 448 | 26,664 | 0 | 0 |
| Node | 448 | 430 | 25,989 | 0 | 18 |
| Chromium | 448 | 374 | 25,981 | 192 | 225 |
| Firefox | 448 | 374 | 25,981 | 191 | 225 |
| WebKit | 448 | 374 | 25,981 | 189 | 225 |
| Windows (Node) | 448 | 427 | 25,989 | 4 | 19 |

Compared group by group with the run on r14004 (`tests/suite-check.py`):
no regressions on any platform.

- Windows (Node): `RexxInfo` passes with `SysVersion()` saying
  `Windows 10.0.26100`; `SysSleep` failed once this time (`flaky`). Left:
  `class/File` 3 (`TEST_FILE_TIMESTAMPS`,
  `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY`, a `flaky` `*_FRACTIONS`),
  DateTime's `TEST_SETSTARTOFWEEK` (an error), ooSockets (not built, 18
  groups).
- Firefox: `class/File`'s `flaky` `*_FRACTIONS`, 3 this time (4 before).

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

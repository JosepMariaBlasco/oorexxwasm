# The official test suite on r14178 (test/trunk r14178, the series on trunk r14178)

20 December 2026. All six in GitHub Actions (`suite.yml`), run 50615354418
(`4c1c580`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14098-series.md`](suite-platforms-r14098-series.md),
what reaches WebAssembly: main/trunk r14099 (#2246), r14108 and r14109 (links on
a Windows host and under Node), r14118 and r14125 (`canRead`, `canWrite` and
`SysFileDelete` ask the system), r14120 (#2250), r14127 (#2251), r14177
(`LINES()` and `CHARS()` of a pipe under Node on Windows, and of a device), with
their tests. The series is unchanged.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 462 | 462 | 26,742 | 0 | 0 |
| Node | 462 | 441 | 26,006 | 0 | 0 |
| Chromium | 462 | 384 | 25,985 | 193 | 210 |
| Firefox | 462 | 384 | 25,985 | 192 | 210 |
| WebKit | 462 | 384 | 25,985 | 189 | 210 |
| Windows (Node) | 462 | 437 | 26,006 | 4 | 0 |

Compared group by group with the run on r14098 (`tests/suite-check.py`): no
regressions natively, under Node or on Windows.

- In the browsers, `LINES`, `SysFileXXX` and `ADDRESS` have new tests that run
  commands through the shell, and there is none: `LINES` and `SysFileXXX`
  passed before and do not now. None of the old tests fails.
- Three new groups: ooSockets' `HostNames` and `IsReachable` (not built for
  WebAssembly), and `WindowsRegistry` (native Windows only, nothing to test
  on these platforms).
- Windows (Node): `class/File` (a file time one microsecond off) and
  `SysSleep`, both `flaky`; `rexxhide` and `rexxpaws` are not built.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

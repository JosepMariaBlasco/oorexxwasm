# The official test suite on r14098 (test/trunk r14098, the series on trunk r14098)

15 December 2026. All six in GitHub Actions (`suite.yml`), run 49593541793
(`d0ef6cc`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14074-series.md`](suite-platforms-r14074-series.md):
main/trunk r14075 (ooSockets), r14078-r14088 (Windows extensions), r14090
(#2245, `SysGetKey` and signals), r14094 (`checksum.cls`), r14097 (damaged
message catalogs, and their names on a Windows host; ours). test/trunk: their
tests, and r14098, RexxUtil's on the hosts (ours). The series is unchanged.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 459 | 459 | 26,663 | 0 | 0 |
| Node | 459 | 440 | 25,992 | 0 | 0 |
| Chromium | 459 | 385 | 25,971 | 191 | 206 |
| Firefox | 459 | 385 | 25,971 | 190 | 206 |
| WebKit | 459 | 385 | 25,971 | 186 | 206 |
| Windows (Node) | 459 | 437 | 25,992 | 3 | 0 |

Compared group by group with the run on r14074 (`tests/suite-check.py`):
no regressions on any platform. The seven new groups end `ok` on all six.

- What r14074 changed has tests now: under Node `SysGetMessage` runs (22 tests;
  it ran none), `SysGetKey` too, and `SysQueryProcess`, `SysGetErrorText`,
  `SysForkWait`, `SysMkDir` and, on a Windows host, `SysFileErrors` are new.
  In a browser most of their tests have nothing to check (no commands, no
  processes) and pass without an assertion.
- Windows (Node): `SysSleep` fails once this time (`flaky`); `class/File` and
  `class/RexxContext`, also `flaky`, pass.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

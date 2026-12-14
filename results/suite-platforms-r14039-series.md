# The official test suite on r14039 (test/trunk r14039, the series on trunk r14039)

14 December 2026. All six in GitHub Actions (`suite.yml`), run 49252827522
(`844bb9d`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14032-series.md`](suite-platforms-r14032-series.md):
main/trunk r14033-r14039: ooDialog 4.3.0, #2230 (a misaligned read in
`RexxString::getObjectHashCode`), #2231 (the error display through a NULL
frame), and Jon's r14036/r14039 (RFE #894): DateTime's
`StartOf('Week',,,'Locale')` asks the registry (`reg query`) on any host on
Windows (WINDOWSNT, NODE, JAVA), a browser (BROWSER) and a host without an
answer take the default instead of raising 48.2. test/trunk r14037
(ooSockets' tests only). The series byte-identical.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 450 | 450 | 26,623 | 0 | 0 |
| Node | 450 | 431 | 25,916 | 0 | 0 |
| Chromium | 450 | 376 | 25,908 | 192 | 206 |
| Firefox | 450 | 376 | 25,908 | 190 | 206 |
| WebKit | 450 | 376 | 25,908 | 186 | 206 |
| Windows (Node) | 450 | 427 | 25,916 | 7 | 0 |

Compared group by group with the run on r14032 (`tests/suite-check.py`):
no regressions on any platform.

- `class/DateTime` passes on all six: its `TEST_SETSTARTOFWEEK` error (48.2,
  no `locale` command) is gone in the browsers and on Windows. That the
  registry is read was measured apart, `tests/windows/startofweek.rex`
  (runs 49247886676 native r14039 and 49247890287 Node with the change):
  registry 6, StartOf gives 7 (Sunday) in both, where the default is 1.
- Windows (Node): `class/File` (4), and this time `SysFileTree`, `SysSleep`
  and rxsock's `streamSocketClass` with one failure each, all `flaky` in
  `tests/suite-browser/known.tsv`; they passed in the run on r14032 but
  `File`.
- Node: every group that is built passes; the 19 that do not are ooSockets.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

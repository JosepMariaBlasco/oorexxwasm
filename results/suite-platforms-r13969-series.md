# The official test suite on r13969 (test/trunk r13969, the series on trunk r13969)

11 December 2026. All six in GitHub Actions (`suite.yml`, run 48813542816,
`423f524`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13928-series.md`](suite-platforms-r13928-series.md):
main/trunk has a Windows host's names as native Windows gives them (file
names, `~`, FILESPEC's drive, devices, a period or a space at the end of a
name, names as stored, SysFileTree's patterns, the temporary path), its
commands (CD, a drive and SET in process, `WASM_CMD_NOT_STARTED`), its
hidden files and RexxUtil's error codes (r13933–r13968), bug #2220 (r13954)
and #2218 (r13946), and changes ooSockets; test/trunk has their tests, six
groups that ask `.File~separator` whether they run on Windows (r13960,
r13969) and three new ooSockets groups.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 447 | 445 | 26,626 | 2 | 0 |
| Node | 447 | 428 | 25,979 | 2 | 17 |
| Chromium | 447 | 374 | 25,971 | 192 | 224 |
| Firefox | 447 | 374 | 25,971 | 190 | 224 |
| WebKit | 447 | 374 | 25,971 | 188 | 224 |
| Windows (Node) | 447 | 419 | 25,979 | 21 | 18 |

Compared group by group with the run on r13929 (`tests/suite-check.py`):

- New groups everywhere: `extensions/sockets/Handles`, `UnixDatagramSocket`
  and `Urgent`; natively they pass, in WebAssembly ooSockets is not built
  (one error each, `not-built`).
- native: no regressions.
- Node: no regressions; `class/File` passes (it had 3 failures).
- Windows (Node): no regressions; `bif/ADDRESS`, `keyword/ADDRESS`,
  `QUALIFY`, `OPTIONS` and the samples `scclient`, `scserver`, `sfclient`,
  `sfserver` pass; `class/File` 9 failures to 2 (`TEST_FILE_TIMESTAMPS`,
  libuv's times; `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY`, left as it is).
- Chromium, Firefox, WebKit: `keyword/ADDRESS` has 5 errors more, test/trunk
  r13947's export and unset tests (#2218), which read the variables through
  a `rexx` child process (no processes in a browser); `keyword/CALL` 4
  errors more, `TEST_2217_*` (r13935), the same cause. WebKit: `class/File`
  one failure more, the `*_FRACTIONS` tests (`flaky`).

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

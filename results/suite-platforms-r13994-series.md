# The official test suite on r13994 (test/trunk r13994, the series on trunk r13994)

12 December 2026. All six in GitHub Actions (`suite.yml`, run 48994085768,
`473cb85`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13983-series.md`](suite-platforms-r13983-series.md):
main/trunk has ooSockets' r13984/r13987, bug #2223 (r13990,
`SysFile::hasData()`) and a Windows host's file attributes (r13992:
SysFileTree's `ADHRS` column and masks, messages 48.005/48.006,
`orxWasmFileAttributes()`, Node through `attrib.exe`); test/trunk has
#2223's FIFO tests (r13991) and SysFileTree's `isWindows` by
`.File~separator` (r13993).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 447 | 445 | 26,641 | 2 | 0 |
| Node | 447 | 426 | 25,989 | 4 | 17 |
| Chromium | 447 | 374 | 25,981 | 192 | 224 |
| Firefox | 447 | 374 | 25,981 | 192 | 224 |
| WebKit | 447 | 374 | 25,981 | 189 | 224 |
| Windows (Node) | 447 | 420 | 25,989 | 11 | 18 |

Compared group by group with the run on r13983 (`tests/suite-check.py`):

- Node: `bif/CHARS` and `bif/LINES` fail one test each, #2223's new FIFO
  tests (r13991): Emscripten's NODERAWFS opens every file as seekable, so
  a FIFO is read with a position and Node gives `ESPIPE` (`known.tsv`,
  `upstream`). Not a regression of the port's code: the tests are new.
- Windows (Node): `attrs.rex` (run as the job's program) gives native
  Windows' output line for line. `rexxutil/SysFileTree` fails 2, the two
  Windows-only tests that r13993 lets run on a Windows host: `<>|"` in a
  name (native 123, the host 0) and `\\?\` names over 260 characters (3
  lines, native 74). The four socket `samples` failed together this time
  (`Bind failed: 2`, one port, the suite in parallel: `flaky`);
  `SysSleep` too; `File` 2.
- Browsers: `class/File`'s `flaky` `*_FRACTIONS`; WebKit `keyword/CALL`
  (`stack`).

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

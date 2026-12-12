# The official test suite on r13999 (test/trunk r13999, the series on trunk r13999)

12 December 2026. All six in GitHub Actions (`suite.yml`, run 49002621648,
`460d538`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13994-series.md`](suite-platforms-r13994-series.md):
main/trunk has `common/platform/node/node-streams.js` (r13995, its wrapping
before `main()` since r13999): under Node a FIFO, a socket or a character
device is not seekable, where Emscripten's NODERAWFS opened every file as
seekable and read a FIFO with a position (`ESPIPE`); r13996 ooSockets.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 447 | 445 | 26,644 | 2 | 0 |
| Node | 447 | 428 | 25,989 | 2 | 17 |
| Chromium | 447 | 374 | 25,981 | 192 | 224 |
| Firefox | 447 | 374 | 25,981 | 191 | 224 |
| WebKit | 447 | 374 | 25,981 | 189 | 224 |
| Windows (Node) | 447 | 424 | 25,989 | 7 | 18 |

Compared group by group with the run on r13994 (`tests/suite-check.py`):
no regressions on any platform.

- Node: `bif/CHARS` and `bif/LINES` pass (#2223's FIFO tests).
- Windows (Node): the four socket `samples` passed this time (their port
  collision is `flaky`); `attrs.rex` as native. Left: `CHAROUT`,
  `LINEOUT` (native too), `class/File` 2 (`TEST_FILE_TIMESTAMPS`,
  `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY`), `rexxutil/SysFileTree` 2
  (invalid characters, `\\?\` long paths), `SysSleep` (`flaky`), DateTime's
  `TEST_SETSTARTOFWEEK` (an error), ooSockets (not built, 17 groups).
- Browsers: `class/File`'s `flaky` `*_FRACTIONS`.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

# The official test suite on r13704 (test/trunk r13682, the series on trunk r13704)

Run locally, 29 November 2026, as for r13591
([`suite-platforms-r13592-series.md`](suite-platforms-r13592-series.md)):
Ubuntu 24.04 (x86_64), `TZ=Europe/Madrid`, native and Node as an ordinary
user, Chromium with `tests/suite-browser/run.py`. Firefox, WebKit and Windows
not run (GitHub Actions, on demand): their references stay r13535's.

r13704 is the newest main revision with SourceForge's builds. Since r13591:
fixes #2181, #2182 (HOME unset and "~"), #2183, #2184, #2185, #1743, #2187,
#2188, #2189, #2190, #2193, #2194; RFE #892 (RAISE and THROW ERROR/FAILURE
take a signed number); the Rexx Parser 1.0 (the tree API, the print module,
`Rexx.Parser.DocumentError`). The series only moves (offsets), except in
0009: #2182 rewrote `SysFileSystem::resolveTilde()`, which now does without
HOME what 0009 did, so 0009 keeps only the path delimiter and USERPROFILE on
Windows hosts. test/trunk r13682 adds three groups (`SysEventSem`, and the
Parser's `PrintModule` and `Tree`).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 429 | 425 | 25,930 | 4 | 0 |
| Node | 429 | 426 | 25,921 | 5 | 0 |
| Chromium | 429 | 375 | 25,913 | 179 | 173 |

Compared with r13591 (`tests/suite-check.py`, with
`results/suite-*-r13592-series.csv`): no regressions.

- The three new groups pass natively and under Node; in Chromium
  `SysEventSem` runs two of its tests as a `rexx` child process (RC 127, no
  processes in the browser), and the Parser's pass.
- `extensions/parser/BIFs` passes now under Node and in Chromium: test/trunk
  r13596 made its `TEST_BEEP` independent of 64 bits.
- Native: `Ticker` one failure (a timing test, under load with two jobs on
  two cores; it passes when run alone, `known.tsv`, flaky).
- Chromium: the new tests of #2182 (`QUALIFY`, `ADDRESS`), #2185
  (`SysMutexSem`, `SysEventSem`) and #1743 (`Object`) run a `rexx` child
  process (`known.tsv`, processes); `File` one failure more (flaky).

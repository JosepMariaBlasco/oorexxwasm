# The official test suite on r13979 (test/trunk r13979, the series on trunk r13979)

12 December 2026. All six in GitHub Actions (`suite.yml`, run 48951760756,
`e889d15`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13969-series.md`](suite-platforms-r13969-series.md):
main/trunk has Node on Windows hosts (r13972, oorexxwasm's 0002 until
then), bug #2222 (r13970, rxsock's resolver), bug #1396 (r13973,
NOTREADY:EOF at the end of a stream), ooSockets (r13975) and RFE #894
(r13978, DateTime's StartOf and EndOf); test/trunk has their tests
(r13971, r13974, r13976, r13978) and five more groups that ask
`.File~separator` whether they run on Windows (r13979: STREAM, Stream,
rexx_command, SysSearchPath, rxQueue; RexxInfo expects `rexx.cmd` under
Node on Windows).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 447 | 445 | 26,637 | 2 | 0 |
| Node | 447 | 428 | 25,987 | 2 | 17 |
| Chromium | 447 | 374 | 25,979 | 193 | 224 |
| Firefox | 447 | 374 | 25,979 | 191 | 224 |
| WebKit | 447 | 374 | 25,979 | 190 | 224 |
| Windows (Node) | 447 | 424 | 25,987 | 8 | 18 |

Compared group by group with the run on r13969 (`tests/suite-check.py`):
no regressions on any platform.

- native, Node: the same groups pass; Stream's six #1396 tests pass.
- Windows (Node): `bif/STREAM`, `class/RexxInfo`, `rexxutil/SysSearchPath`,
  `utilities/rexx/rexx_command` and `utilities/rxqueue/rxQueue` pass;
  `class/Stream` from 7 failures to 1 (`TEST_STATE_ERROR`: Node opens
  files shared, so reopening one for `write replace` does not fail as
  natively). `class/File` 4 failures (2 on r13969): `TEST_FILE_TIMESTAMPS`
  and `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY` as before, and this time
  both `*_FRACTIONS` (libuv may lose a microsecond, `flaky`). Left:
  `CHAROUT` and `LINEOUT` (native too), `SysSleep`'s
  `TEST_SLEEP_CONCURRENT` (`flaky`), `DateTime`'s `TEST_SETSTARTOFWEEK`
  (the locale's first weekday: no `locale` command on Windows), and
  ooSockets (not built, 17 groups).
- Chromium, Firefox, WebKit: `rxsock/socketClass` one failure more,
  `TEST_HOSTINFO_THREADS` (r13971, #2222; 18 of its lookups fail). WebKit:
  `class/File` one failure more, the `*_FRACTIONS` tests (`flaky`).

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

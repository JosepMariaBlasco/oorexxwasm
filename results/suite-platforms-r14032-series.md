# The official test suite on r14032 (test/trunk r14032, the series on trunk r14032)

13 December 2026. All six in GitHub Actions (`suite.yml`), run 49134195633
(`4fdb4cd`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14013-series.md`](suite-platforms-r14013-series.md):
main/trunk r14014-r14032: #2225 (hostemu's EXECIO buffers), #2226 (SEEK
and RECLENGTH), #2228 (`::ROUTINE EXTERNAL` in a second package), #2229
(`::requires` of one file by two activities at once), ooSockets'
revocation steps 2 and 3, RFE #687 (`checksum.cls`, the `.Checksum` class;
r14032 embeds its native side, `rxchecksum`, in every WebAssembly build and
packages `checksum.cls` for Node and the browsers). test/trunk: the group
`extensions/checksum/checksum` (63 tests) and `extensions/sockets/Online`.

**Each group now runs as its own file** (`rexx GROUP.testGroup`, oorexxwasm
`5038eb9`), not as `testOORexx.rex -R DIR -f NAME`, which also ran a group
of the same name below DIR (`base/rexxutil/SysFileTree` ran
`platform/windows/SysFileTree` too). Where those `windows/` groups have no
tests (every platform here) the counts do not change; what changes is how
a group whose `::requires` fails is counted: ooSockets' groups end with
Error 43 before any summary, `noresult`, where `testOORexx.rex` counted
`fail`, one error. Those 18 groups are the only "regressions" against
r14013.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 450 | 450 | 26,623 | 0 | 0 |
| Node | 450 | 431 | 25,916 | 0 | 0 |
| Chromium | 450 | 375 | 25,908 | 191 | 207 |
| Firefox | 450 | 375 | 25,849 | 188 | 199 |
| WebKit | 450 | 374 | 25,908 | 188 | 207 |
| Windows (Node) | 450 | 429 | 25,916 | 3 | 1 |

Compared group by group with the run on r14013 (`tests/suite-check.py`):
no regressions on any platform but ooSockets' 18 (above).

- Node: every group that is built passes; the 19 that do not are ooSockets
  (not built for WebAssembly), `Online` among them.
- Windows (Node): left, `class/File` 3 (`TEST_FILE_TIMESTAMPS`,
  `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY`, a `flaky` `*_FRACTIONS`) and
  DateTime's `TEST_SETSTARTOFWEEK` (an error); `SysSleep` passed this time.
- `checksum` passes on all six.
- Within their known causes (`flaky`/`stack`): `class/File` 3 or 4 in the
  browsers, Firefox's `keyword/CALL` crashed (`stack`), WebKit's `SysSleep`
  failed once.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

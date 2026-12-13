# The official test suite on r14001 (test/trunk r14004, the series on trunk r14001)

13 December 2026. All six in GitHub Actions (`suite.yml`): Node, Chromium,
Firefox, WebKit and Windows (Node on windows-latest) in run 49096315693
(`aac61ac`, the series on trunk r14000); native (the same patched tree,
Ubuntu) in run 49097890926 (`85b72b4`, on trunk r14001: test/trunk r14002's
new `extensions/sockets/Revocation` needs r14001's revocation lists, which
r14000 did not have, 3 failures and 15 errors natively there). r14001
changed ooSockets only, which the WebAssembly builds leave out: the series
and the WebAssembly builds are the same on both.

Since [`suite-platforms-r13999-series.md`](suite-platforms-r13999-series.md):
main/trunk r14000 has a Windows host check SysFileTree's names as Windows
does (no `<`, `>`, `|` or `"`, a colon only second or sixth, once), Node
give NODERAWFS's open a name with `/` (Emscripten cut each `/`-part at 255
characters, so a `\` name over 255 was not found) and make every open on a
Windows host itself (a sharing violation is `ERROR:13`, not `ERROR:16`);
r14001 ooSockets' revocation lists. test/trunk r14002 `Revocation`, r14004
bug #2224 (SysFileTree's ATTRIB with an AF_UNIX socket in the temporary
directory).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 448 | 446 | 26,662 | 2 | 0 |
| Node | 448 | 428 | 25,989 | 2 | 18 |
| Chromium | 448 | 374 | 25,981 | 192 | 225 |
| Firefox | 448 | 374 | 25,981 | 192 | 225 |
| WebKit | 448 | 374 | 25,981 | 189 | 225 |
| Windows (Node) | 448 | 426 | 25,989 | 4 | 19 |

Compared group by group with the run on r13999 (`tests/suite-check.py`):
no regressions on any platform.

- Windows (Node): `rexxutil/SysFileTree` passes (r14000); `SysSleep`
  passed this time (`flaky`). Left: `CHAROUT`, `LINEOUT` (native too),
  `class/File` 2 (`TEST_FILE_TIMESTAMPS`,
  `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY`), DateTime's
  `TEST_SETSTARTOFWEEK` (an error), ooSockets (not built, 18 groups).
- Every WebAssembly platform: `Revocation` is one more ooSockets group, not
  built (one error).
- Firefox: `class/File`'s `flaky` `*_FRACTIONS`, 4 this time (3 before).

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

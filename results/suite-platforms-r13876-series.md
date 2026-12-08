# The official test suite on r13876 (test/trunk r13876, the series on trunk r13876)

8 December 2026. All six in GitHub Actions (`suite.yml`, run 48075059751):
native (the same patched tree, Ubuntu), Node, Chromium, Firefox, WebKit,
Windows (Node on windows-latest). WebKit's results are taken from the
job's log: the suite ran and was compared, and the upload of its artifact
failed (`ETIMEDOUT`).

Since [`suite-platforms-r13856-series.md`](suite-platforms-r13856-series.md),
main/trunk has the fix of bug #2209, found by this port (r13875: on Unix, for
a name that does not exist, a `..` after a name starting with a dot removed
two names, and after two slashes none; code the port shares), bug #2208
(r13872: `SysFile::read` reads a request at least as large as the buffer
straight into the caller's memory) and changes to ooSockets
(`extensions/sockets`), which the WebAssembly builds leave out. Of the 13
patches only 0001 is re-exported, for the offsets of its hunks in
`SysFileSystem.cpp`. test/trunk adds two tests to `QUALIFY` (#2209, r13876),
one to `Stream` (#2208), a new ooSockets group, `DNS`, and tests to seven
others: 443 groups.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 443 | 441 | 26,498 | 2 | 0 |
| Node | 443 | 427 | 25,933 | 5 | 13 |
| Chromium | 443 | 375 | 25,925 | 191 | 194 |
| Firefox | 443 | 375 | 25,925 | 190 | 194 |
| WebKit | 443 | 376 | 25,925 | 188 | 194 |
| Windows (Node) | 443 | 417 | 25,933 | 40 | 14 |

Compared group by group with the run on r13856 (run 47819308683): on every
platform `QUALIFY` has two more tests and `Stream` one more, and they pass
(the groups' failures are the ones they had); natively the new group passes
and seven ooSockets groups have more tests; on the WebAssembly platforms
the new group fails with one error, as the other ooSockets groups (not
built for WebAssembly: `not-built` in `tests/suite-browser/known.tsv`).
Besides those, only groups known to vary differ (`flaky`): `RexxContext`
under Node (passes), `File` in Chromium (3 failures, 4 before) and on
Windows (13, 11 before: `TEST_FILE_LASTACCESSED` and
`TEST_FILE_LASTMODIFIED`, on file times), `CALL` and `SysSleep` in WebKit
(pass), `SysFileTree` on Windows (passes).

Every group that does not pass has its cause in `known.tsv`; the list in
`suite-platforms-r13844-series.md` holds, with thirteen ooSockets groups in
place of ten.

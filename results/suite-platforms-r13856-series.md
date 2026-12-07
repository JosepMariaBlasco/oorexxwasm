# The official test suite on r13856 (test/trunk r13856, the series on trunk r13856)

7 December 2026. All six in GitHub Actions (`suite.yml`, run 47819308683):
native (the same patched tree, Ubuntu), Node, Chromium, Firefox, WebKit,
Windows (Node on windows-latest).

Since [`suite-platforms-r13844-series.md`](suite-platforms-r13844-series.md),
main/trunk (r13845, r13848, r13851, r13854) changed only ooSockets
(`extensions/sockets`), which the WebAssembly builds leave out: the series
applies as it is, and the interpreter is the same but for its revision.
test/trunk adds two ooSockets groups, `Certificates` (r13849) and `Lookup`
(r13852), and tests to six others: 442 groups.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 442 | 440 | 26,406 | 2 | 0 |
| Node | 442 | 426 | 25,930 | 6 | 12 |
| Chromium | 442 | 375 | 25,922 | 192 | 193 |
| Firefox | 442 | 375 | 25,922 | 190 | 193 |
| WebKit | 442 | 374 | 25,922 | 190 | 193 |
| Windows (Node) | 442 | 416 | 25,930 | 39 | 13 |

Compared group by group with the run on r13843 (run 47666173503): natively,
the two new groups pass and six ooSockets groups have more tests; on the
WebAssembly platforms the two new groups fail with one error each, as the
other ooSockets groups (not built for WebAssembly: `not-built` in
`tests/suite-browser/known.tsv`). Besides those, only groups known to vary
differ (`flaky`): `RexxContext` under Node (one failure), `File` in
Firefox (2 failures, 3 before), `SysSleep` in WebKit (one failure) and on
Windows (passes now), `SysFileTree` on Windows (one failure).

Every group that does not pass has its cause in `known.tsv`; the list in
`suite-platforms-r13844-series.md` holds, with twelve ooSockets groups in
place of ten.

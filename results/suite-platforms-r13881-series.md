# The official test suite on r13881 (test/trunk r13881, the series on trunk r13881)

9 December 2026. All six in GitHub Actions (`suite.yml`, run 48246878760):
native (the same patched tree, Ubuntu), Node, Chromium, Firefox, WebKit,
Windows (Node on windows-latest).

Since [`suite-platforms-r13877-series.md`](suite-platforms-r13877-series.md):
the layer common to every WebAssembly build, patch 0001 until now, is in
trunk since r13881, as it was in the series (`oorexxwasm` `2753441`), so
the series is the other twelve patches, renumbered 0001–0012, with no
change but numbers and offsets. main/trunk r13878 changes ooSockets (a UDP
or DTLS server on every address answers from the address it was sent
to), which the WebAssembly builds leave out; test/trunk r13879 its tests.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 443 | 441 | 26,501 | 2 | 0 |
| Node | 443 | 427 | 25,933 | 5 | 13 |
| Chromium | 443 | 375 | 25,925 | 191 | 194 |
| Firefox | 443 | 375 | 25,925 | 192 | 194 |
| WebKit | 443 | 375 | 25,925 | 188 | 194 |
| Windows (Node) | 443 | 416 | 25,933 | 35 | 14 |

Compared group by group with the run on r13877 (run 48083472194,
`tests/suite-check.py`): no regressions on any platform. The differences
are all in groups known to vary (`flaky` or `stack` in
`tests/suite-browser/known.tsv`): `SysFileTree` passes under Node and on
Windows, and `SysSleep` on Windows; `File` has 3 failures in Chromium (4
before) and in WebKit (2 before): its `*_FRACTIONS` tests; `CALL` fails in
WebKit (`TEST_STACKSIZE`, which depends on the WebKit of the runner).
Native has 3 tests more: test/trunk r13879's in `extensions/sockets`.

Every group that does not pass has its cause in `known.tsv`; the list in
`suite-platforms-r13877-series.md` holds.

# The official test suite on r14049 (test/trunk r14049, the series on trunk r14049)

14 December 2026. All six in GitHub Actions (`suite.yml`), run 49270577737
(`94dca4c`; the Node job ran again after SourceForge cut an SVN checkout,
E120106): native (the same patched tree, Ubuntu), Node, Chromium, Firefox,
WebKit and Windows (Node on windows-latest).

Since [`suite-platforms-r14039-series.md`](suite-platforms-r14039-series.md):
main/trunk r14040 (ooSockets: the tests' environment variables only in
builds with `OOSOCKETS_TEST_SWITCHES`), r14044 (rexxapi), r14045
(SysFileTree's directory part on a host on Windows as written, as native's
`_fullpath()`; ours), r14046-r14049 (JAVA's WASI build and host:
oorexxjava's four patches; shared with Emscripten's builds only a weak
hook in `RexxTools.cpp`, and code under `ORX_WASI`/`__wasi__`). test/trunk
unchanged since r14037. The series byte-identical.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 450 | 450 | 26,581 | 0 | 0 |
| Node | 450 | 431 | 25,916 | 0 | 0 |
| Chromium | 450 | 376 | 25,908 | 192 | 206 |
| Firefox | 450 | 376 | 25,908 | 191 | 206 |
| WebKit | 450 | 376 | 25,908 | 187 | 206 |
| Windows (Node) | 450 | 429 | 25,916 | 4 | 0 |

Compared group by group with the run on r14039 (`tests/suite-check.py`):
no regressions on any platform.

- Native: `extensions/sockets/Lookup` runs no tests now (it adds them only
  where `testSwitches()`, test builds with `OOSOCKETS_TEST_SWITCHES`, which
  r14040 keeps out of ooRexx's own build); `Online` 23 tests (19).
- Windows (Node): `class/File` 3 and `SysSleep` 1 (both `flaky`);
  `SysFileTree` and rxsock's `streamSocketClass` pass.
- The three browsers fail in the same 74 groups (as on r14039); only the
  number of `class/File`'s flaky failures differs.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

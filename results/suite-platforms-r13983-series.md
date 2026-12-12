# The official test suite on r13983 (test/trunk r13983, the series on trunk r13983)

12 December 2026. All six in GitHub Actions (`suite.yml`, run 48960926139,
`0b10ab2`): native (the same patched tree, Ubuntu), Node, Chromium,
Firefox, WebKit, Windows (Node on windows-latest).

Since [`suite-platforms-r13979-series.md`](suite-platforms-r13979-series.md):
main/trunk has bug #2221 (r13980), #2222's follow-up (r13981, RxSock
formats IPv4 addresses itself) and sharing modes on a Windows host
(r13982: `RX_SH_*` under `ORX_WASM`, `orxWasmOpen()`, Node keeps
`RX_SH_DENYRW` with libuv's `UV_FS_O_EXLOCK`); test/trunk has RexxInfo's
`rexx.cmd` for any hosted platform on Windows (r13983).

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 447 | 445 | 26,637 | 2 | 0 |
| Node | 447 | 428 | 25,987 | 2 | 17 |
| Chromium | 447 | 374 | 25,979 | 191 | 224 |
| Firefox | 447 | 374 | 25,979 | 192 | 224 |
| WebKit | 447 | 374 | 25,979 | 187 | 224 |
| Windows (Node) | 447 | 425 | 25,987 | 6 | 18 |

Compared group by group with the run on r13979 (`tests/suite-check.py`):
no regressions on any platform.

- Windows (Node): `class/Stream` passes (`TEST_STATE_ERROR`, the sharing
  modes); `SysSleep` passed this time. Left: `CHAROUT` and `LINEOUT`
  (native too); `class/File` 3 (`TEST_FILE_TIMESTAMPS`,
  `TEST_ISCASESENSITIVE_FSUTIL_WINDOWS_ONLY`, and one `*_FRACTIONS`,
  `flaky`); `class/RexxContext` 1 this time
  (`TEST_INTERPRETER_THREAD_INVOCATION`, `flaky`); `DateTime`'s
  `TEST_SETSTARTOFWEEK` (an error: no `locale` command on Windows);
  ooSockets (not built, 17 groups). oorexxjava's sharing probe
  (`tests/windows/sharing.rex`, run as the job's program): 37 of 64 second
  opens refused, native Windows 53, none that native allows.
- Chromium, Firefox, WebKit: `rxsock/socketClass` one failure fewer
  (`TEST_HOSTINFO_THREADS` passes since r13981); `class/File` moves with
  its `flaky` `*_FRACTIONS`; WebKit `keyword/CALL` one failure fewer.

The CSVs are the run's artifacts as they came. Every group that does not
pass has its cause in `tests/suite-browser/known.tsv`.

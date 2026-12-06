# The official test suite on r13815 (test/trunk r13814, the series on trunk r13815)

6 December 2026. All six in GitHub Actions (`suite.yml`, run 47646183276):
native (the same patched tree, Ubuntu), Node, Chromium, Firefox, WebKit,
Windows (Node on windows-latest).

r13815 is the family's revision one day after r13807
([`suite-platforms-r13810-series.md`](suite-platforms-r13810-series.md)):
json.cls, yaml.cls and Package options for bug #2203 (r13811), and the fix
to the `Throw()` API's error path (r13815), which made the native
`API/oo/METHOD` group hang in GitHub Actions on r13807. test/trunk r13814
fixes `streamSocketClass` (TCP may deliver two sends in two reads). The
series moves by offsets.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 440 | 438 | 26,283 | 2 | 0 |
| Node | 440 | 427 | 25,983 | 5 | 10 |
| Chromium | 440 | 375 | 25,975 | 192 | 191 |
| Firefox | 440 | 375 | 25,975 | 192 | 191 |
| WebKit | 440 | 376 | 25,975 | 188 | 191 |
| Windows (Node) | 440 | 415 | 25,983 | 46 | 11 |

Compared with r13810's references (`tests/suite-check.py`): no regressions.
Every group that does not pass has the cause given there and in
`tests/suite-browser/known.tsv`:

- Native: `CHAROUT` and `LINEOUT` (`TEST_STDOUT_START`, `TEST_LINE_TRANSIENT`:
  a positioned write to stdout is no error when stdout is a file, as in the
  runner). `API/oo/METHOD` passes (it hung in GitHub Actions on r13807).
- Node: those two, the ten ooSockets groups (not built for WebAssembly: one
  error each) and `File` (flaky). `socketClass` and `streamSocketClass` pass
  in this run.
- The browsers: no processes (49 groups), ooSockets (10), no listening
  sockets (2), and `File`, `RexxInfo`, `CALL` (stack: Chromium and Firefox), `TRACE`.
- Windows: ooSockets (10), processes and `cmd.exe` (9), Windows-host
  differences (`bif/ADDRESS`, `SysUnix`, `rxapi`), `LINEOUT`, `File`,
  `RexxInfo`.

## After the platform name changed (same revisions)

`PARSE SOURCE` and `.RexxInfo~platform` now say `NODE` or `BROWSER`
instead of `EMSCRIPTEN`. test/trunk r13814 does not know those names. Run
again here under Node and in Chromium, the whole suite, with these
differences and no others:

- the groups restricted to `UNIX` no longer run (`SysUnix`,
  `SysGetMessage`, `tilde`, `rxapi`: 54 tests), nor do those restricted to
  every known system but macOS (`SysEventSem`, `SysMutexSem`: 7 tests; in
  the browsers both failed before);
- `RexxInfo`: `TEST_REXXINFO_PLATFORM` fails. It wants the platform to be
  the first word of `SysVersion()`, which still says `Emscripten`
  (`known.tsv`, `platform-name`): Node passes 426 groups, one fewer;
- `Stream` under Node: `test_stream_stdin_socket_2173`, skipped by name for
  `EMSCRIPTEN`, runs and passes (6 assertions more).

The `RexxInfo` row of the Node and Chromium references is the new one.
Firefox, WebKit and Windows were not run again: their references keep the
old row, and a run there reports `RexxInfo` as one failure more.

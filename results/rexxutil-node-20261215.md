# RexxUtil under Node against native ooRexx, 15 December 2026

Base r14068. "Before" is r14068; "after", r14068 with
`tests/main-patches/rexxutil-host.patch`. What it means for a program is in
[`docs/rexxutil.md`](../docs/rexxutil.md).

## How it was measured

- **Windows**: `tests/windows/rexxutil.rex`, one fact per line, run with native
  ooRexx (`windows-native.yml`, run 49512490386) and under Node before
  (`suite.yml`, run 49512486794) and after (runs 49533221037, 49535127634), and
  diffed. `SysGetKey` on a real console (ConPTY), `tests/windows/getkey/`: native
  run 49535132034, Node run 49535127634, the same keys (`61 62 0D`).
- **Linux**: the same kind of probe, as an ordinary user, with `SysGetKey` and
  `SysCls` on a pseudo-terminal; 100 messages of a `gencat` catalog identical to
  native, the same catalog in BSD's format, and 40 damaged ones read without a
  crash.
- **The suite, after**: Node on Linux, 452 groups, 25920 tests, no failure and no
  regression; Node on Windows, whole, no regression; Chromium, the groups of
  RexxUtil and `class/File`, no regression. `class/File` fails now and then
  in its `*_FRACTIONS` tests, as before (`tests/suite-browser/known.tsv`).
- **Native builds**: every translation unit identical with the change, on Linux
  (296), macOS (296) and Windows (337); `native-unchanged.yml`, run 49537762582.

**The suite did not show any of this**: under Node, the group `SysGetMessage`
and all of `rexxutil/platform/windows` end `ok` having run no test.

## Linux host

| | Native | Before | After |
|---|---|---|---|
| `SysQueryProcess` PTIME, PMEM | real | 4.000 s, 0 | real |
| PPRIO, PGID | real | 20, -1 | real |
| `SysSetPriority(, -5)` | 0 | 1, not set | 0, set |
| `SysGetMessage`, a real catalog | the message | not found | the message |
| `SysGetKey` | at the key | waits for Enter, echoes | at the key |
| `umask 002`: directory, file | 775, 664 | 755, 644 | 775, 664 |
| `SysFork`, `SysWait` | work | -1, 0 | 43.1 |

## Windows host

| | Native | Before | After |
|---|---|---|---|
| `SysGetErrorText(5)`, `(32)` | Access is denied.; The process cannot access the file because it is being used by another process. | I/O error; Broken pipe | as native (the 53 codes tried) |
| `SysFileMove` to itself, or in another case | 0, the name stays | 183 | 0, the name stays |
| `SysFileMove`, no source, the target exists | 2 | 183 | 2 |
| `SysFileMove` of a file onto a directory | 183 | 5 | 183 |
| `SysFileCopy` of a directory | 5 | 5, an empty file left | 5 |
| `SysFileCopy` to itself; a wildcard | 32; 123 | 183; 2 | 32; 123 |
| A bad name: `SysMkDir`, `SysFileDelete` | 123, 123 | 22, 2 | 123, 123 |
| `SysRmDir` of a file | 267 | 3 | 267 |
| `SysFileDelete` of a junction | 5 | 0, deleted | 5 |
| `SysSetFileDateTime`, month 13 | -1 | 0 | -1 |
| `SysGetFileDateTime(f, "C")` | the creation time | SYNTAX | the creation time |
| A broken link: exists; in `SysFileTree` | 1; `0 A----` | 0; another file's data | 1; `0 A----` |
| A link to a file: `SysIsFile` | 0 | 1 | 0 |
| `SysQueryProcess("PPRIO")` | a name | 20 | a name |
| `SysSetPriority(0, "NORMAL")` | 0 | SYNTAX | 0 |
| `SysSetPriority`, a level other than 0 | 0 | SYNTAX | 50 |
| `SysCls`, output not a console | 6 | 0, writes escapes | 6 |
| `SysFileCopy` of a file open in a stream | 32 | 0 | 0 |
| Semaphores: time out; manual reset | 258; kept | 121; not kept | the same as before |

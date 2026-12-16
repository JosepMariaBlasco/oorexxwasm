# RexxUtil in ooRexx for WebAssembly

How the functions of RexxUtil behave when ooRexx runs under Node (on Linux
and on Windows) and in a browser, compared with native ooRexx. Measured on
15 December 2026 by running the same programs natively and under Node on both
systems; the detail is in
[`results/rexxutil-node-20261215.md`](../results/rexxutil-node-20261215.md).

**This describes main/trunk from r14074 on** (`SysGetMessage`, from r14097: until
then a Windows host did not find a catalog named with `\`). What was different before it is in
the last section.

## The rule

- The functions are those of ooRexx for Unix, whatever the host. One that no
  host can offer is not there: calling it is error 43.1.
- On a Windows host, the functions that are there answer what ooRexx for
  Windows answers: its return codes, its texts, its rules for files.
- What the host does not tell is an error, never an invented value.

## Not there

| Functions | Where |
|---|---|
| `SysFork`, `SysWait` | Nowhere: a WebAssembly program cannot be duplicated, and has no child processes |
| `SysLinVer` | Use `SysVersion` |
| The 32 functions that only ooRexx for Windows has (below) | Nowhere, on a Windows host either |

`RxWinExec`, `SysBootDrive`, `SysCurPos`, `SysCurState`, `SysDriveInfo`,
`SysDriveMap`, `SysFileSystemType`, `SysFromUnicode`, `SysGetLongPathName`,
`SysGetShortPathName`, `SysIni`, `SysIsFileCompressed`, `SysIsFileEncrypted`,
`SysIsFileNotContentIndexed`, `SysIsFileOffline`, `SysIsFileSparse`,
`SysIsFileTemporary`, `SysPulseEventSem`, `SysShutDownSystem`,
`SysSwitchSession`, `SysSystemDirectory`, `SysTextScreenRead`,
`SysTextScreenSize`, `SysToUnicode`, `SysVolumeLabel`, `SysWaitNamedPipe`,
`SysWinDecryptFile`, `SysWinEncryptFile`, `SysWinGetDefaultPrinter`,
`SysWinGetPrinters`, `SysWinSetDefaultPrinter`, `SysWinVer`.

On a Windows host, `SysCreatePipe`, `SysGetMessage` and `SysGetMessageX` are
there, though ooRexx for Windows does not have them. To ask whether a function
exists: `rxFuncQuery("SysFork")` is 0 if it does.

## Under Node

| Function | On a Linux host | On a Windows host |
|---|---|---|
| `SysGetKey` | As natively: the key, without Enter. Uses the `stty` command | As natively, Enter being `'0D'x` |
| `SysGetErrorText` | The texts of the C library that the build carries (musl), not the system's: some are worded differently, and a number may have none | Windows' own texts, in the system's language, asked of `net helpmsg` (the first time, for each code) |
| `SysQueryProcess` | `PID`, `PPID`, `PGID`, `PPRIO`, `PTIME`, `PMEM`, `PSWAPS` and `PRCVDSIG`, the host's. `PMEM` and `PTIME` include Node itself | The same but `PGID` (error 40.1). `PPRIO` is a name (`NORMAL`, `IDLE`...), as on Windows. `TID`, `TPRIO` and `TTIME` are errors. `PTIME` does not give the creation time |
| `SysSetPriority` | As natively | By class, as on Windows. Node cannot set the level of a thread: a level other than 0 or `NORMAL` returns 50 and sets nothing |
| `SysGetMessage`, `SysGetMessageX` | Read real catalogs, as `gencat` writes them on Linux or in BSD's format | The same |
| `SysCreatePipe` | Two descriptors inside the interpreter: no other process has them. Of little use without `SysFork` | The same |
| `SysFileDelete` of a broken link | Deletes it (native ooRexx answers 13 and does not) | Deletes it, as natively |
| `SysFileTree` of a broken link | Date, size and permissions are not its own (natively too) | As natively |
| A broken link to a directory (`mklink /d`, or a junction) | As natively | It is taken for a link to a file, because Node does not say what it was made for: `SysIsFileDirectory` is 0, `SysFileTree` lists it with the files, and `SysFileDelete` deletes it (natively 1, with the directories, and 5) |
| `SysFileCopy` of a file this program has open | As natively | Copies it (natively 32) |
| New files and directories | The process's `umask`, as natively | |

The rest of the file functions, `SysFileSearch`, `SysSearchPath`,
`SysTempFileName`, `SysVersion` and `SysCls` gave the same as native ooRexx in
every case tried. The order in which `SysFileTree` lists a directory on Linux
is the host's, and may differ.

### Ctrl-C while `SysGetKey` waits

Node handles signals between operations, and waiting for a key is one: on Linux,
a Ctrl-C pressed during `SysGetKey` raises `HALT` after the next key.

### Semaphores

The semaphore functions are obsolete; the classes `.EventSemaphore` and
`.MutexSemaphore` replace them. Within a process they work, with the Unix
return codes on every host: a wait that times out is 121 (258 on Windows), every
event semaphore resets itself, and a thread that asks again for its own mutex
waits. **A named semaphore is not shared between processes**, although opening
and posting it from another process answers as if it were.

## In a browser

There is no process to ask about: `SysQueryProcess` answers `PID` and `PPID`
with constants, and any other option is error 40.1; `SysSetPriority` returns 1.
Files are those of the page's file system in memory. (This paragraph is from the
code: only the test suite's groups were run in a browser.)

## Before r14074

Under Node: `SysGetKey` waits for Enter and shows the
key even with `NOECHO`; `SysQueryProcess` gives a constant `PTIME` (4 seconds),
`PMEM` 0, `PPRIO` 20 and `PGID` -1; `SysSetPriority` returns 1; `SysGetMessage`
does not find any catalog; `SysFork` returns -1 and `SysWait` 0; new files lose
the permissions of `umask 022` as well. On a Windows host `SysGetErrorText`
gives Unix's texts for Windows' codes, and several file functions return other
codes than native ooRexx.

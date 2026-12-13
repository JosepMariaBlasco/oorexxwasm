# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `wasmsystem.patch` | `wasmsystem.cls` (class `WasmSystem`, class methods only: `toolchain`, `toolchainVersion`, `target`, `runtime`, `runtimeVersion`, `host`, `hostVersion`), its native side `rxwasmsys` (embedded, every WebAssembly build), the host function `orxWasmHostInfo()` (`SysWasmHost.hpp`; Emscripten's answers in `SysProcessEmscripten.cpp`), and `SysVersion()` asking the host first: under Node what native ooRexx says on that machine, `BROWSER` in a browser.  With the suite: `rexxinfo-sysversion-hosted.patch` |
| `datetime-locale-windows-host.patch` | DateTime's `StartOf('Week',,,'Locale')` on a host on Windows (NODE, JAVA): the registry's `iFirstDayOfWeek` through `reg query` instead of `locale first_weekday` (test_setStartOfWeek, 48.2); proposed to its author, 13/12/2026 |
| (before) | `windows-host-names.patch` until r14000, `node-streams-prerun.patch` until r13999, `node-streams.patch` until r13995, `windows-attributes.patch` until r13992, `windows-sharing.patch` until r13982, `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937, `windows-trailing-names.patch` until r13942, `windows-device-names.patch` until r13948, `windows-tilde.patch` until r13952, `filespec-colon.patch` until r13954, `windows-filespec-drive.patch` until r13956, `windows-commands.patch` until r13959, `windows-temporary-path.patch` until r13964, `windows-names.patch` (and its main/trunk part `windows-names-trunk.patch`, and `control-comment.patch`, a control for `windows-native.yml`) until r13968 |

A file stays here while it is being tried; it goes once the change is in
trunk.

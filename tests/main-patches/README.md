# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `node-file-times.patch` | `common/platform/node/node-times.js` (new) and `cmake/wasm-emscripten.cmake`: the Node command line's file times, to the microsecond and before 1970 (Emscripten's `__syscall_utimensat` and `SYSCALLS.writeStat` replaced for `rexx_node`) |
| (gone) | `windows-host-unc-roots.patch`, in trunk since r13933 |

A file stays here while it is being tried; it goes once the change is in
trunk.

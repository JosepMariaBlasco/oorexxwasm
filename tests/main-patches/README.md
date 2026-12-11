# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `windows-commands.patch` | (over the series, git format) A Windows host runs CD/CHDIR, D: and SET in process as native Windows does (`HostShell::inProcess()`), and a command that could not be started is a FAILURE with RC 1 (`WASM_CMD_NOT_STARTED`); with `tests/suite-patches/platform-by-host.patch` |
| (gone) | `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937, `windows-trailing-names.patch` until r13942, `windows-device-names.patch` until r13948, `windows-tilde.patch` until r13952, `filespec-colon.patch` until r13954, `windows-filespec-drive.patch` until r13956 |

A file stays here while it is being tried; it goes once the change is in
trunk.

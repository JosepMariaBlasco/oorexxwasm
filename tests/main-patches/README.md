# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `windows-attributes.patch` | made on r13983 with the series: a Windows host's file attributes. Two messages, 48.005 and 48.006 (`rexxmsg.xml` and the six generated files); `.File~isHidden` raises 48.005 when the host cannot tell; SysFileTree on a host whose names are its own selects by the mask, sets with the new mask and shows `ADHRS` (`?` unknown, errors when a mask needs an unknown one); host functions `orxWasmFileAttributes()`, `orxWasmSetFileAttributes()`; Node answers them and `orxWasmFileHidden()` with `attrib.exe` |
| (before) | `windows-sharing.patch` until r13982, `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937, `windows-trailing-names.patch` until r13942, `windows-device-names.patch` until r13948, `windows-tilde.patch` until r13952, `filespec-colon.patch` until r13954, `windows-filespec-drive.patch` until r13956, `windows-commands.patch` until r13959, `windows-temporary-path.patch` until r13964, `windows-names.patch` (and its main/trunk part `windows-names-trunk.patch`, and `control-comment.patch`, a control for `windows-native.yml`) until r13968 |

A file stays here while it is being tried; it goes once the change is in
trunk.

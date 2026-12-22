# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `trunk-r14265.patch` | main/trunk from the base r14207 to r14265 (`svn diff -r 14207:14265`), to run bug #2295's tests (r14264/r14265) under Node on Windows before moving the base; goes when the base moves |
| (before) | `pipe-instances.patch` until r14206, `windows-keys.patch` until r14199, `node-pipes.patch` until r14186, `node-stdin.patch` until r14177, `windows-access.patch` until r14125, `node-access.patch` until r14118, `semaphore-timeout.patch` until r14111, `node-directory-links.patch` until r14109, `windows-links.patch` (oorexxjava's) until r14108, `catalog-checks.patch` until r14097, `rexxutil-host.patch` until r14074, `windows-case-sensitive.patch` until r14065, `pre1970-microseconds.patch` until r14056, `windows-pre1970-times.patch` until r14052, `sysfiletree-host-dirs.patch` until r14045, `startofweek-r14039.patch` until the base r14039, `datetime-locale-windows-host.patch` (ours, 13/12, taken by its author as r14036/r14039), `wasmsystem.patch` until r14009/r14010, `windows-host-names.patch` until r14000, `node-streams-prerun.patch` until r13999, `node-streams.patch` until r13995, `windows-attributes.patch` until r13992, `windows-sharing.patch` until r13982, `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937, `windows-trailing-names.patch` until r13942, `windows-device-names.patch` until r13948, `windows-tilde.patch` until r13952, `filespec-colon.patch` until r13954, `windows-filespec-drive.patch` until r13956, `windows-commands.patch` until r13959, `windows-temporary-path.patch` until r13964, `windows-names.patch` (and its main/trunk part `windows-names-trunk.patch`, and `control-comment.patch`, a control for `windows-native.yml`) until r13968 |

A file stays here while it is being tried; it goes once the change is in
trunk.

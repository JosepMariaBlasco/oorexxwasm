# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `windows-trailing-names.patch` | A period or a space at the end of a name on a Windows host, as Windows takes it: `WindowsFileNames::canonicalize()` (what goes to trunk; `node-pre.js`'s part is in patch 0002) |
| (gone) | `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937 |

A file stays here while it is being tried; it goes once the change is in
trunk.

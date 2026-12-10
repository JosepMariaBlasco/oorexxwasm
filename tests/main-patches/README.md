# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `windows-tilde.patch` | A Windows host's names have no `~`: `qualify('~')` is `<cwd>\~`, `directory('~')` and `cd ~` go to a directory named `~`, as natively (`tests/windows/tilde.rex`) |
| (gone) | `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937, `windows-trailing-names.patch` until r13942, `windows-device-names.patch` until r13948 |

A file stays here while it is being tried; it goes once the change is in
trunk.

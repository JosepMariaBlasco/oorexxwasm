# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| (none now) | `windows-host-unc-roots.patch` was here until trunk r13933 had it |

A file stays here while it is being tried; it goes once the change is in
trunk.

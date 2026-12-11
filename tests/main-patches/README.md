# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `windows-filespec-drive.patch` | #2220's fix (r13954) and a Windows host's FILESPEC drive as Windows's, up to the first colon (`HostFileNames::pathStart()`): `\\?\C:\x`, `NUL:`, `LPT1:x.y` as natively (`tests/windows/filespec.rex`); with `tests/suite-patches/filespec-colon.patch` |
| (gone) | `windows-host-unc-roots.patch` until trunk r13933, `node-file-times.patch` until r13937, `windows-trailing-names.patch` until r13942, `windows-device-names.patch` until r13948, `windows-tilde.patch` until r13952, `filespec-colon.patch` until r13954 |

A file stays here while it is being tried; it goes once the change is in
trunk.

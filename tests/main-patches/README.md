# Changes to main/trunk, to try before they are committed

`suite.yml` takes one of these files as `inputs[main_patch]=NAME`: it is
applied (`svn patch`) after the series, so the WebAssembly build is
compiled, and the suite runs on it. Each file is an `svn diff` made from
the root of a main/trunk working copy.

| File | What it changes |
|---|---|
| `windows-host-unc-roots.patch` | `interpreter/platform/hosted/SysFileSystemWindowsHost.cpp`, the file names of a Windows host: a UNC root alone (`\\server`, `\\server\share`, `\\?\`, `\\.\NUL`) stays as it is instead of getting a `\`; `C:` alone on the current drive is the current directory; `\\server\\share` is `\\server\share` |

A file stays here while it is being tried; it goes once the change is in
trunk.

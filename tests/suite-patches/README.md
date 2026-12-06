# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` and `windows-native.yml` take one as their
`test_patch` input, to run the suite with the change before it is
committed. A patch goes away once test/trunk has it.

| Patch | Made on | What |
|---|---|---|
| `hosted-names.patch` | r13814 | `NODE`, `BROWSER`, `JAVA` (and `EMSCRIPTEN`, `WASI`) are hosts, not operating systems: known to the suite (`.ooRexxUnit.hostedOSes`, `.ooRexxUnit.isHosted`), and out of `restrictOS("UNIX")` |

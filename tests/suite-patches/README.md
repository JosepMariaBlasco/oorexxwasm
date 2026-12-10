# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` takes one's name as its `test_patch` input, and
`windows-native.yml` its path (`tests/suite-patches/NAME.patch`), to run
the suite with the change before it is committed. A patch goes away once test/trunk has it.

Now:

| Patch | What it changes |
|---|---|
| `environmentEntries-hosted-endofline.patch` | `base/runtime.objects/environmentEntries.testGroup`: on a hosted platform (`.ooRexxUnit.isHosted`) the host decides the line end at run time, so `.endofline` must be `'0A'x` or `'0D0A'x` and the same as `.RexxInfo~endofline` (Node on a Windows host answers `'0D0A'x`); elsewhere unchanged. |

Earlier ones: the last, `host-separators.patch` (the framework's directory
and path separators are the interpreter's, `.File~separator` and
`.File~pathSeparator`), is in test/trunk since r13877; before it, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

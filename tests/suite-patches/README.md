# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` takes one's name as its `test_patch` input, and
`windows-native.yml` its path (`tests/suite-patches/NAME.patch`), to run
the suite with the change before it is committed. A patch goes away once test/trunk has it.

Now: `filespec-colon.patch`, FILESPEC's `testDrive02` (Windows: the drive up to the first colon; a colon after the last delimiter ended the process), with `tests/main-patches/filespec-colon.patch`.

Before, `environmentEntries-hosted-endofline.patch` (on a hosted platform
`.endofline` is the host's: `'0A'x` or `'0D0A'x`, the same as
`.RexxInfo~endofline`), is in test/trunk since r13922; before it,
`host-separators.patch` (the framework's directory
and path separators are the interpreter's, `.File~separator` and
`.File~pathSeparator`), is in test/trunk since r13877; before it, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

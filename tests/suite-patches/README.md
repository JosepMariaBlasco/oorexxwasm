# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` takes one's name as its `test_patch` input, and
`windows-native.yml` its path (`tests/suite-patches/NAME.patch`), to run
the suite with the change before it is committed. A patch goes away once test/trunk has it.

Now: `platform-by-host.patch`: `bif/ADDRESS`, `keyword/ADDRESS`, `bif/QUALIFY` and `class/File` ask "Windows?" with `.File~separator == "\\"` (Windows natively or as the host of NODE) instead of the platform's name; the seventeen tests that took their Unix branch under Node on Windows.

Before, `filespec-colon.patch` (FILESPEC's `testDrive02`, bug #2220), is in test/trunk since r13955; before it, `environmentEntries-hosted-endofline.patch` (on a hosted platform
`.endofline` is the host's: `'0A'x` or `'0D0A'x`, the same as
`.RexxInfo~endofline`), is in test/trunk since r13922; before it,
`host-separators.patch` (the framework's directory
and path separators are the interpreter's, `.File~separator` and
`.File~pathSeparator`), is in test/trunk since r13877; before it, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

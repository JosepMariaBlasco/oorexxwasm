# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` and `windows-native.yml` take one as their
`test_patch` input, to run the suite with the change before it is
committed. A patch goes away once test/trunk has it.

None now. The last one, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

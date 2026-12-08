# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` takes one's name as its `test_patch` input, and
`windows-native.yml` its path (`tests/suite-patches/NAME.patch`), to run
the suite with the change before it is committed. A patch goes away once test/trunk has it.

- `qualify-dotdot.patch` (against r13856): two tests in
  `base/bif/QUALIFY.testGroup` for a `..` after a name that starts with a
  dot and after more than one separator (Unix `normalizePathName()`; the
  fix to main/trunk tried with it is
  `tests/windows-native-trial/normalizepathname-dotdot-r13856.patch`).
  Until main/trunk has the fix they fail on Unix and on our platforms.

The last one committed, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

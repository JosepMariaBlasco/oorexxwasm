# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` takes one's name as its `test_patch` input, and
`windows-native.yml` its path (`tests/suite-patches/NAME.patch`), to run
the suite with the change before it is committed. A patch goes away once test/trunk has it.

- `host-separators.patch` (against r13856): the framework's directory and
  path separators (`.ooRexxUnit.directory.separator`, `.path.separator`,
  `OOREXXUNIT.CLS`) are the file system's as the interpreter gives them
  (`.File~separator`, `.File~pathSeparator`), not chosen by the operating
  system's name. Nothing changes on an operating system; under Node on
  Windows they are `\` and `;`.

The last one committed, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

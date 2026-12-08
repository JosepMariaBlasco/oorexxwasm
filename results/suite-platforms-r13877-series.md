# The official test suite on r13877 (test/trunk r13877, the series on trunk r13877)

8 December 2026. All six in GitHub Actions (`suite.yml`, run 48083472194):
native (the same patched tree, Ubuntu), Node, Chromium, Firefox, WebKit,
Windows (Node on windows-latest).

Since [`suite-platforms-r13876-series.md`](suite-platforms-r13876-series.md),
two things changed, and they go together. The series: under Node on
Windows the interpreter gives file names as Windows does, with backslashes
(`C:\dir\file`: patches 0001 and 0009), and takes them with either slash.
test/trunk r13877: the suite's framework takes its directory and path
separators from the interpreter (`.File~separator`, `.File~pathSeparator`)
and not from the operating system's name, so on a host that is not an
operating system the tests build their expected names with the host's
delimiters. main/trunk is as at r13875.

| | groups | passing | tests | failures | errors |
|---|---:|---:|---:|---:|---:|
| native (same series) | 443 | 441 | 26,498 | 2 | 0 |
| Node | 443 | 426 | 25,933 | 6 | 13 |
| Chromium | 443 | 375 | 25,925 | 192 | 194 |
| Firefox | 443 | 375 | 25,925 | 192 | 194 |
| WebKit | 443 | 376 | 25,925 | 186 | 194 |
| Windows (Node) | 443 | 414 | 25,933 | 37 | 14 |

Compared group by group with the run on r13876 (run 48075059751): native,
Node and the browsers are the same but for groups known to vary; **on
Windows three groups have fewer failures**, `File` (9, 13 before; 11 in
the runs before that), `QUALIFY` (1, 2 before) and `ADDRESS` (5, 6
before), and no group has more but for ones known to vary. Those
(`flaky` in `tests/suite-browser/known.tsv`): `SysFileTree` under Node
and on Windows (`TEST_TREE_DIRECTORY`, one failure each; under Node for
the first time in these runs), `RexxContext` and `SysSleep` on Windows
(one failure each: three groups fewer pass there than on r13876, and
they are these), `File` in the browsers (4, 4 and 2 failures: its
`*_FRACTIONS` tests).

What still fails on Windows in the three groups: in `QUALIFY`,
`TEST_QUALIFY_TILDE_HOME_UNSET`; in `ADDRESS`,
`TEST_COMMAND_CD_TILDE_HOME_UNSET`, `TEST_COMMAND_SET`,
`TEST_ENVIRONMENT_INITIAL`, `TEST_ENVIRONMENT_SHELL` and
`TEST_ENVIRONMENT_UNIX`; in `File`, `TEST_ABSOLUTEPATH`,
`TEST_FILE_ACCESSED_FRACTIONS`, `TEST_FILE_LASTMODIFIED_FRACTIONS`,
`TEST_FILE_TIMESTAMPS`, `TEST_ISCASESENSITIVE_DIRECTORY`,
`TEST_ISCASESENSITIVE_FILE`, `TEST_SEARCHPATH_ONE_ARG`,
`TEST_SEARCHPATH_TWO_ARGS` and
`TEST_TEMPORARYPATH_ENVIRONMENT_VARIABLES_UNIX`: tests that decide by the
system's name what a shell or a file system is like.

Every group that does not pass has its cause in `known.tsv`; the list in
`suite-platforms-r13844-series.md` holds, with thirteen ooSockets groups in
place of ten.

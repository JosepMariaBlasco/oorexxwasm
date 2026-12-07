# Trial inputs for `windows-native.yml`

Changes that are already in ooRexx's SVN, to try the workflow with, each at
the revision before its commit:

- `orexxole-main.patch`, `orexxole-test.patch`: bug #2203 in `orexxole.cpp`
  and its test (main/trunk r13832), from
  [oorexx-bugs](https://github.com/JosepMariaBlasco/oorexx-bugs)
  `patches/bug-2203-orexxole`; `git diff` style (`-p1`). Revision 13831.
- `hosted-names.patch`: the hosts that are not an operating system
  (test/trunk r13844); `svn diff` style (`-p0`). Revision 13843.
- `hello.rex`: a program to run with each build.
- `calls/`: two programs, one calling the other: `program` given as
  `tests/windows-native-trial/calls tests/windows-native-trial/calls/main.rex`
  (the directory copied, `main.rex` run).

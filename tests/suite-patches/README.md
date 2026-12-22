# Changes to ooRexx's test suite that are not in test/trunk yet

Each file is an `svn diff` of test/trunk (`patch -p0` in its top
directory). `suite.yml` takes one's name as its `test_patch` input, and
`windows-native.yml` its path (`tests/suite-patches/NAME.patch`), to run
the suite with the change before it is committed. A patch goes away once test/trunk has it.

Now: none. The last one, `device-prefix-hosts.patch` (`QUALIFY`'s
`test_qualify_arg_device_prefix` and `Stream`'s `test_named_pipe_forward_slashes`,
bug #2268's tests, run on Windows as a host too), is in test/trunk since r14249;
before it, `named-pipes.patch` (`Stream`, #2265's tests of named
pipes run under NODE on Windows too), is in test/trunk since r14207; before it,
`lines-pipe.patch` (`LINES`, `test_lines_stdin_pipe`: a
loop until `LINES` is 0 reads all that a pipe gives), is in test/trunk since
r14178; before it, `windows-access.patch` (`File`,
`test_canread_canwrite_windows`: links and files in use; only on Windows), is in
test/trunk since r14126; before it, `file-access.patch` (`File`,
`test_canread_canwrite_unix`: `canRead` and `canWrite` as the shell's `test`,
also through links; only on Unix), is in test/trunk since r14119; before it, `semaphore-timeout.patch` (`EventSemaphore`,
`test_wait_until_a_whole_second`, bug #2248; only on the hosts) and
`directory-links.patch` (`File`, `test_list_by_the_name_of_a_link`: a directory
listed by the name of a link), are in test/trunk since r14112 and r14110;
before them, `rexxutil-host-tests.patch` (RexxUtil's new groups
`SysQueryProcess`, `SysGetErrorText`, `SysForkWait`, `SysMkDir` and
`SysFileErrors`; `SysGetMessage` and `SysGetKey` run on the hosts), is in
test/trunk since r14098; before it, `rexxinfo-sysversion-hosted.patch` (`RexxInfo` compares `SysVersion()` with `.RexxInfo~platform` only when the platform is not hosted), is in test/trunk since r14011; before it, `sysfiletree-host-windows.patch` (`SysFileTree`'s `isWindows` asks `.File~separator`), is in test/trunk since r13993; before it, `rexxinfo-hosted-windows.patch` (`RexxInfo` expects `rexx.cmd` for any hosted platform on Windows, NODE and JAVA), is in test/trunk since r13983; before it, `windows-host-checks.patch` (the root check of `STREAM` and `Stream`, `rexx_command`'s two long-argument tests, `SysSearchPath`'s shell and `rxQueue`'s current directory ask `.File~separator`; `RexxInfo` expects `rexx.cmd` under Node on Windows), is in test/trunk since r13979; before it, `windows-host-tests.patch` (`OPTIONS` and `SysFileTree`'s bracket check ask `.File~separator`), is in test/trunk since r13969; before it, `platform-by-host.patch` (four groups ask the interpreter whether it is Windows: `.File~separator == "\\"`), is in test/trunk since r13960; before it, `filespec-colon.patch` (FILESPEC's `testDrive02`, bug #2220), is in test/trunk since r13955; before it, `environmentEntries-hosted-endofline.patch` (on a hosted platform
`.endofline` is the host's: `'0A'x` or `'0D0A'x`, the same as
`.RexxInfo~endofline`), is in test/trunk since r13922; before it,
`host-separators.patch` (the framework's directory
and path separators are the interpreter's, `.File~separator` and
`.File~pathSeparator`), is in test/trunk since r13877; before it, `hosted-names.patch` (the hosts that are not an
operating system: `NODE`, `BROWSER`, `JAVA`), is in test/trunk since r13844.

# ooRexx for WebAssembly

[![qualify](https://github.com/JosepMariaBlasco/oorexxwasm/actions/workflows/qualify.yml/badge.svg)](https://github.com/JosepMariaBlasco/oorexxwasm/actions/workflows/qualify.yml)

[Open Object Rexx](https://www.oorexx.org/) (ooRexx) compiled to WebAssembly
with Emscripten, so that the real interpreter runs in the browser and under
Node.js: threads, the RexxAPI, external commands, sockets, and access from
Rexx to JavaScript and to the page.

**Try it:** the [ooRexx Playground](https://rexx.epbcn.com/oorexx-wasm/) runs
ooRexx in your browser (needs a browser with cross-origin isolation:
current Chrome, Edge, Firefox or Safari), and
[*ooRexx in a web page*](https://rexx.epbcn.com/oorexx-wasm/example/) is a
page scripted in Rexx with `<script type="text/rexx">` (its source:
[`web/`](web/)).
[*Grokking in Rexx*](https://rexx.epbcn.com/oorexx-wasm/grok/) is a neural
network written in ooRexx that learns modular addition in the browser and
draws itself learning (its source: [`playground/grok/`](playground/grok/)).

**Install it:** `npm install -g oorexxwasm` for Node.js (Linux, macOS,
Windows), or the zips of the
[releases](https://github.com/JosepMariaBlasco/oorexxwasm/releases) for web
pages and for the Playground: see [`INSTALL.md`](INSTALL.md).

This repository is not a fork of ooRexx. It holds a **series of patches** on
top of ooRexx SVN trunk, plus the scripts, tests and pages built around them.
The port was proposed for inclusion in ooRexx in
[RFE #879](https://sourceforge.net/p/oorexx/feature-requests/879/) (the
updates to that request are in [`rfe/`](rfe/)); development goes on here, and
the series is cut as the work needs.

## The patch series

Applied in order on top of ooRexx SVN trunk **r14188** (the minimum)
(`https://svn.code.sf.net/p/oorexx/code-0/main/trunk`):

| Patch | What it adds |
|---|---|
| 0001 | `.JSObject`: JavaScript objects from Rexx (the worker's and the page's), events, Rexx objects in JavaScript, Rexx from the page |
| 0002 | `ADDRESS JDOR`: Rony G. Flatscher's JDOR drawing commands on the browser's canvas (an example environment) |
| 0003 | `ADDRESS FETCH`: HTTP from Rexx commands (an example environment) |
| 0004 | `ADDRESS DOM`: building and driving the page from Rexx commands (an example environment) |
| 0005 | Command environments written in JavaScript: `.JSCommandHandler`, a JavaScript function as one of the interpreter's `.CommandHandler`s |

What every WebAssembly build needs, Emscripten or WASI (`ORX_WASM`), is in
ooRexx itself since trunk r13881: static libraries, the RexxAPI in-process,
embedded extension packages, libraries linked in instead of `dlopen()`,
host errno values, HALT from the host, `rexxc`/`rxqueue`/`rxsubcom` in the
`rexx` executable, and the host functions for commands and paths
(`SysWasmHost.hpp`). That code is in directories of its own,
`platform/hosted`, that every such build compiles whatever its platform
directory, and the platform's files call it under a short
`#if defined(ORX_WASM)`, without telling one host from another: where
hosts differ, that layer asks the host (weak functions, and an object each
for the file names, the command shell and the RexxAPI daemon), and it has
what a Windows host answers too. A WASI build needs nothing from this
series (ooRexx on the JVM,
[`oorexxjava`](https://github.com/JosepMariaBlasco/oorexxjava), adds what is
WASI's alone). Emscripten's build and base runtime (threads as pthreads,
the native stack check, the clock, the user, rxsock over WebSockets, MEMFS;
how to build: item 5 of `CMake-build-readme.txt`) are in ooRexx too, since
trunk r13890, and so is its Node command line (external commands, host
paths, signals; the target `rexx_node`), since r13892, with its RexxAPI
daemon (queues, registrations and the macrospace shared between
processes, like native `rxapi`) since r13914, and its real TCP/UDP sockets and
name resolution since r13916, and its browser runtime (the target `rexx_web`,
the page's `platform/browser/ooRexx.js`, one Web Worker per run, interactive
stdin, output marked as plain, trace or error) since r13923, and its test
builds with the test suite's native libraries linked in (the targets
`rexx_node_test`, `rexx_web_test`) since r13929, and Node on Windows
(Windows file names, `;` in `PATH` lists, commands through `cmd.exe`, the
RexxAPI daemon on a named pipe, `.cmd` launchers) since r13972. The series is
the rest of Emscripten's port; its platform code is in `platform/emscripten`
(what Node and the browsers share), `platform/node` and `platform/browser`,
and `platform/unix` has none of it. 0001 is
`.JSObject`, which
[`docs/ooRexx-WASM-and-JavaScript.md`](docs/ooRexx-WASM-and-JavaScript.md)
specifies. 0002, 0003 and 0004 are example command environments built on
it; 0003 and 0004 are written in Rexx on the interpreter's own command
environments written in Rexx (`.CommandHandler`, since trunk r13288:
[RFE #882](https://sourceforge.net/p/oorexx/feature-requests/882/)), and
0005 makes JavaScript functions command environments of the same kind, as
`.JSObject`'s specification describes. (Until r13288 the series carried
that mechanism as a patch of its own, `cmdhandler`; the core's version
replaced it. Until 01/11/2026 the first two patches were one, and from
then until 09/12/2026 the series began with the generic layer, so that
every patch had a number seven higher than now; until r13890 (09/12/2026) it
began with Emscripten's build and base runtime, six higher, until r13892
with the Node command line, five higher, until r13914 with the RexxAPI
daemon, four higher, until r13916 with real sockets, three higher, until
r13923 with the browser runtime, two higher, and until r13929 with the test
builds, one higher; until r13972 Node on Windows was 0002, so the examples
had one more.) The
patches are in git format and apply with `svn patch` or `git am`;
`patches/SHA256SUMS` lists their hashes.

## Getting started

Linux (or WSL), with `bash`, `svn`, `python3`, `curl` and Node.js 22 or later:

```bash
git clone https://github.com/JosepMariaBlasco/oorexxwasm
oorexxwasm/scripts/setup-env.sh
```

`setup-env.sh` checks out ooRexx at the base revision, applies the patches
and installs a build. Everything goes into the directory that contains your
clone (`$ORX_WASM_WORK`, overridable), next to it:

```
oorexx/        ooRexx trunk r14188 + patches
build-wasm/    bin/ (Node and browser, MEMFS), bin-node/ (Node CLI), bin-web/ (pages)
saved-build/   the prebuilt binaries it downloaded
emsdk/         Emscripten, only when compiling
```

If the branch [`saved-build`](../../tree/saved-build) has binaries that match
the current patches, `setup-env.sh` downloads them and you are done in about
a minute. Otherwise, or with `--rebuild`, it installs Emscripten 6.0.12 and
compiles (a few minutes).

Then:

```bash
W=$ORX_WASM_WORK                          # the directory that contains the clone
$W/build-wasm/bin-node/rexx -e 'say "Hello from" .RexxInfo~platform'
$W/build-wasm/bin-node/rexx program.rex   # host files, host commands, real sockets
```

The port's documentation is [`docs/wasm-port.md`](docs/wasm-port.md) (it was
`wasm/README.md` in the patched tree until 09/12/2026); how to build is also
item 5 of the patched tree's `CMake-build-readme.txt`.

## Tests

```bash
tests/qualify.sh            # one command: Node, the Node CLI, Chromium, the web build and the playground
```

`qualify.sh` asserts every check and exits non-zero on any failure. GitHub
Actions runs it on demand
([`.github/workflows/qualify.yml`](.github/workflows/qualify.yml)); when the
patches change, the workflow compiles them and, on `main`, publishes the new
binaries to the branch `saved-build` (a working copy can publish them too:
`scripts/save-build.sh`, `scripts/publish-build.sh`); with `rebuild` it
compiles from scratch. It needs
`pip install websockets playwright` (Chromium for the browser part). The
port's own tests are in [`tests/wasm/`](tests/wasm/) (in the patched tree
until 09/12/2026): `qualify-node.sh` and `web-api.py`, which it runs, and
`qualify-node-cli.sh`.

**Native builds unchanged?** `scripts/native-unchanged.py BASE NEW` compares two
ooRexx trees (main/trunk without and with a change): the files that differ,
`unifdef` without the WebAssembly symbols, both trees configured with CMake
and compared per target, and every native translation unit preprocessed
and compared (about 20 s on Linux). UNCHANGED means the native compilers get
the same input: building is enough, the native test suites need not run.
[`native-unchanged.yml`](.github/workflows/native-unchanged.yml) runs it on
Linux, macOS and Windows (MSVC) for a revision and a patch (or the first N
of `patches/`).

The **official ooRexx test suite** (test/trunk at the same revision as the
interpreter) runs with `tests/run-suite.sh` under Node and with
`tests/suite-browser/run.py` in Chromium, Firefox and WebKit, on the variants
with the test suite's native libraries (`build-wasm/bin-node-test`,
`bin-web-test`, the targets `rexx_node_test` and `rexx_web_test`: the API
test groups need them).
Results on
r14178 with today's series (test/trunk r14178), 462 test groups (all in
GitHub Actions; native is the same patched tree):

| | groups passing |
|---|---:|
| native (same series) | 462 |
| Node | 441 |
| Chromium | 384 |
| Firefox | 384 |
| WebKit | 384 |
| Windows (Node) | 437 |

Every difference with native has a known cause (mostly: no processes in the
browser, and test/trunk r13515 and later run many tests as child processes;
ooSockets is not built for WebAssembly):
[`results/suite-platforms-r14178-series.md`](results/suite-platforms-r14178-series.md),
for r14098
[`results/suite-platforms-r14098-series.md`](results/suite-platforms-r14098-series.md),
for r14074
[`results/suite-platforms-r14074-series.md`](results/suite-platforms-r14074-series.md),
for r14068
[`results/suite-platforms-r14068-series.md`](results/suite-platforms-r14068-series.md),
for r14049
[`results/suite-platforms-r14049-series.md`](results/suite-platforms-r14049-series.md),
for r14039
[`results/suite-platforms-r14039-series.md`](results/suite-platforms-r14039-series.md),
for r14032
[`results/suite-platforms-r14032-series.md`](results/suite-platforms-r14032-series.md),
for r14013
[`results/suite-platforms-r14013-series.md`](results/suite-platforms-r14013-series.md),
for r14001
[`results/suite-platforms-r14004-series.md`](results/suite-platforms-r14004-series.md),
for r13999
[`results/suite-platforms-r13999-series.md`](results/suite-platforms-r13999-series.md),
for r13994
[`results/suite-platforms-r13994-series.md`](results/suite-platforms-r13994-series.md),
for r13983
[`results/suite-platforms-r13983-series.md`](results/suite-platforms-r13983-series.md),
for r13979
[`results/suite-platforms-r13979-series.md`](results/suite-platforms-r13979-series.md),
for r13969
[`results/suite-platforms-r13969-series.md`](results/suite-platforms-r13969-series.md),
for r13929
[`results/suite-platforms-r13928-series.md`](results/suite-platforms-r13928-series.md),
for r13906
[`results/suite-platforms-r13907-series.md`](results/suite-platforms-r13907-series.md),
for r13881
[`results/suite-platforms-r13881-series.md`](results/suite-platforms-r13881-series.md),
for r13877
[`results/suite-platforms-r13877-series.md`](results/suite-platforms-r13877-series.md),
for r13876
[`results/suite-platforms-r13876-series.md`](results/suite-platforms-r13876-series.md),
for r13856
[`results/suite-platforms-r13856-series.md`](results/suite-platforms-r13856-series.md),
for r13843
[`results/suite-platforms-r13844-series.md`](results/suite-platforms-r13844-series.md),
for r13815
[`results/suite-platforms-r13814-series.md`](results/suite-platforms-r13814-series.md),
for r13807
[`results/suite-platforms-r13810-series.md`](results/suite-platforms-r13810-series.md),
for r13704,
[`results/suite-platforms-r13682-series.md`](results/suite-platforms-r13682-series.md)
and, for r13591,
[`results/suite-platforms-r13592-series.md`](results/suite-platforms-r13592-series.md),
for r13564, r13550, r13535, r13517 and r13514,
[`results/suite-platforms-r13565-series.md`](results/suite-platforms-r13565-series.md),
[`results/suite-platforms-r13553-series.md`](results/suite-platforms-r13553-series.md),
[`results/suite-platforms-r13536-series.md`](results/suite-platforms-r13536-series.md),
[`results/suite-platforms-r13518-series.md`](results/suite-platforms-r13518-series.md),
[`results/suite-platforms-r13515-series.md`](results/suite-platforms-r13515-series.md).
The results on r13564 and r13550 (native, Node, Chromium), r13535 (six platforms), r13517 and r13514 (native, Node, Chromium), r13389 (six platforms, test/trunk r13388), r13379, r13358, r13346, r13344, r13331, r13325, r13299, r13291, r13286, r13284, r13282, r13278, r13275, r13268 and r13263, the previous bases, are kept next to them.

The suite also runs in GitHub Actions on demand
([`.github/workflows/suite.yml`](.github/workflows/suite.yml): Actions >
suite > Run workflow), one job per platform (native, Node, Chromium; Firefox
and WebKit when asked for). Each job compares its run with the reference CSV
in `results/` (`tests/suite-check.py`; with none for the revision, the newest
older one) and fails if a group got worse; the run's summary puts all
platforms side by side.

## Repository layout

- `patches/`: the series.
- `scripts/`:
  - `setup-env.sh`;
  - the saved build (prebuilt binaries on the branch `saved-build`):
    `save-build.sh`, `publish-build.sh`, `build-manifest.sh`;
  - working on the series as git commits: `series-repo.sh`, `series-export.sh`, `export-patch.sh`;
  - the distributions: `npm-package.sh` (npm), `web-package.sh` (the web
    and Playground zips), built and published by
    [`.github/workflows/release.yml`](.github/workflows/release.yml);
  - `relink.sh`, `check-method-signatures.py`.
- `tests/`: `qualify.sh`, probes (Node, browser, recursion, threads), the
  bridge's conversion probe (`conversion-probe/`, run by `qualify.sh`), the
  official suite runners, and the JDOR comparison with the Java handler.
- `playground/`: the ooRexx Playground page and its samples. See
  [`playground/README.md`](playground/README.md).
- `debugger/`: Dom Wise's ooRexx debugger with a front end for web pages: the
  playground's Debug, and `ooRexx-debugger.js`, which debugs the Rexx scripts
  of any page opened with `?rexx-debug=1`. See
  [`debugger/README.md`](debugger/README.md).
- `web/`: the browser distribution's own files (example page with
  `<script type="text/rexx">`, `serve.mjs`, `.htaccess`, README), packed with
  the web build by `scripts/web-package.sh`.
- `npm/`: the npm package's launchers, README and tests (`scripts/npm-package.sh`).
- `examples/`: a command environment written in Rexx (`ADDRESS SQLITE`).
- `docs/`: [*ooRexx/WASM and JavaScript*](docs/ooRexx-WASM-and-JavaScript.md), the specification of `.JSObject`, kept up to date with the implementation; `docs/posted/` holds each version as it was posted to the ooRexx developers' list; [*RexxUtil in ooRexx for WebAssembly*](docs/rexxutil.md), what its functions do under Node and in a browser.
- `notes/`: design notes (threads and recursion, Node commands, rxapi and
  sockets, `.JSObject`, FETCH and DOM, the suite in the browser, provenance).
- `results/`: the official test suite's results, as CSV.

## Upstream

Problems found along the way were reported upstream:
- ooRexx bugs #2093–#2096, all fixed in trunk (r13251–r13254), and #2104;
- Emscripten issues and pull requests #27885–#27890 (two of them merged
  fixes that will let the port drop its workarounds);
- Deno issue #36983.

## Credits and license

The port started from Tom Dyer's "dev1" patch, contributed under the CPL 1.0
(see [`notes/provenance.md`](notes/provenance.md)). JDOR is
Rony G. Flatscher's (BSF4ooRexx). The playground uses the
[Rexx Parser](https://github.com/JosepMariaBlasco/rexx-parser) and includes
JDOR samples from BSF4ooRexx (Apache 2.0, see their `NOTICE`). The debugger
is Dom Wise's [ooRexx debugger](https://sourceforge.net/p/oorexxdebugger/).

**License.** Two licenses, by directory:

- `patches/` is under the **Common Public License 1.0**
  ([`patches/LICENSE`](patches/LICENSE)), the license of ooRexx itself: the
  patches are meant for ooRexx, and they derive from Tom Dyer's dev1,
  contributed under the CPL 1.0.
- Everything else (scripts, tests, the playground, notes, docs) is under the
  **Apache License 2.0** ([`LICENSE`](LICENSE)). Third-party parts keep their
  own licenses: the JDOR samples from BSF4ooRexx (Apache 2.0, `NOTICE`), the
  Rexx Parser (Apache 2.0), the IBM Plex fonts (SIL Open Font License), and
  `debugger/`, Dom Wise's ooRexx debugger and its web front end (MIT,
  `debugger/LICENSE`).

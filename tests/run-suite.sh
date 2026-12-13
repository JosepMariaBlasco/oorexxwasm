#!/usr/bin/env bash
# Run the official ooRexx test suite one test group per process (a crash or
# hang only loses that group) and collect a CSV:
#   group,status,ran,assertions,failures,errors,seconds
# status: ok | fail | crash | timeout | noresult
# Usage: run-suite.sh REXX_CMD OUTDIR [JOBS=2] [TIMEOUT=300] [PATTERN]
#   REXX_CMD: e.g. $ORX_WASM_WORK/build-wasm/bin-node-test/rexx (the variant with
#   the test suite's native libraries, the target rexx_node_test)  or
#   $ORX_WASM_WORK/build-native/bin/rexx (a relative path is made absolute:
#   the groups run from the suite's directory)
#   PATTERN : optional grep -E filter on the group path
#   $SUITE_OPTIONS: extra testOORexx options (e.g. -S: each test case as it starts);
#   with them each group runs through testOORexx.rex -R DIR -f NAME, which also
#   runs a namesake group below DIR; without them, the group file itself
# Needs the suite checked out in $SUITE (default $ORX_WASM_WORK/oorexx-test).
# Groups that share system-wide state through rxapi (the macrospace) run one
# after another at the end, never alongside each other: $SERIAL.
# Resumable: if OUTDIR/results.csv exists, groups that already have a line
# there are skipped and new lines are appended (a VM or CI runner may be
# recycled mid-run, killing it: just run it again).
ORX_WASM_WORK=${ORX_WASM_WORK:-$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." && pwd)}   # where oorexx/, build-wasm/ ... live
set -u
REXX=${1:?}; OUT=${2:?}; JOBS=${3:-2}; TMO=${4:-300}; PAT=${5:-.}
[[ $REXX == */* && $REXX != /* ]] && REXX=$(cd "$(dirname "$REXX")" && pwd)/$(basename "$REXX")
SUITE=${SUITE:-$ORX_WASM_WORK/oorexx-test}
SERIAL=${SERIAL:-'API/classic/CLASSIC|API/oo/FUNCTION|rexxutil/Macrospace'}
mkdir -p "$OUT/logs"; OUT=$(cd "$OUT" && pwd)
cd "$SUITE"
export PATH=$SUITE:$SUITE/framework:$PATH REXX OUT TMO SUITE
# On Windows (Git Bash) the commands the tests run are Windows's (find, sort,
# findstr), not MSYS's: System32 first in the PATH of rexx alone (this script
# needs GNU's timeout, sort and find), as windows-native.yml does
TESTPATH=$PATH; RUNNER=
if [ -n "${SYSTEMROOT:-}" ] && command -v cygpath >/dev/null; then
  TESTPATH=$(cygpath -u "$SYSTEMROOT")/System32:$PATH
  # a launcher script (#!/usr/bin/env bash) with this bash: System32's
  # bash.exe is WSL's
  [ "$(head -c 2 "$REXX")" = '#!' ] && RUNNER=$BASH
fi
export TESTPATH RUNNER
find ooRexx -name '*.testGroup' | grep -E "$PAT" | sort > "$OUT/all.txt"
grep -vE "$SERIAL" "$OUT/all.txt" > "$OUT/groups.txt"
grep -E "$SERIAL" "$OUT/all.txt" > "$OUT/serial.txt"
one() {
  g=$1; id=${g//\//_}; log="$OUT/logs/$id.log"; t0=$(date +%s)
  # each group runs in its own scratch copy dir? no: tests write temp files next
  # to themselves, so groups in the same directory must not run concurrently.
  # stdin from /dev/null: a command a test runs must not eat the list of
  # groups the loops below read (it did under Windows: cmd.exe reads stdin)
  # -k 10: a group that ignores TERM (blocked in a call) is killed, so that
  # one hung group cannot stall the whole run
  # $SUITE_BT (with gdb; $SUITE_GDB, e.g. "sudo gdb"): a group still running
  # 5 s before its timeout gets the backtraces of every rexx and rxapi
  # process in LOG.bt
  if [ -n "${SUITE_BT:-}" ] && command -v gdb >/dev/null; then
    ( sleep $((TMO - 5))
      for p in $(pgrep -x rexx) $(pgrep -x rxapi); do
        echo "== backtrace of $p: $(tr '\0' ' ' < /proc/$p/cmdline)"
        ${SUITE_GDB:-gdb} -p "$p" -batch -ex 'thread apply all bt' 2>&1 | grep -v '^\[New LWP'
      done > "$log.bt" ) &
    bt=$!
  fi
  # the group file itself, with the framework in PATH: testOORexx.rex's -R DIR
  # -f NAME also runs a group of the same name below DIR (SysFileTree,
  # samples); only $SUITE_OPTIONS, which are testOORexx's, need that way
  if [ -n "${SUITE_OPTIONS:-}" ]; then set -- testOORexx.rex -R "$(dirname "$g")" -f "$(basename "$g" .testGroup)" -U $SUITE_OPTIONS
  else set -- "$g"; fi
  timeout -k 10 "$TMO" env PATH="$TESTPATH" $RUNNER "$REXX" "$@" 2>&1 < /dev/null | cat > "$log"
  # stdout a pipe, not the log file: a terminal's or a pipe's stream is
  # transient, as CHAROUT's test_stdout_start and LINEOUT's
  # test_line_transient expect (positioning a file is valid)
  rc=${PIPESTATUS[0]}; t1=$(date +%s)
  if [ -n "${bt:-}" ]; then kill "$bt" 2>/dev/null; wait "$bt" 2>/dev/null; bt=; fi
  ran=$(grep -m1 '^Tests ran:' "$log" | awk '{print $3}')
  asr=$(grep -m1 '^Assertions:' "$log" | awk '{print $2}')
  fl=$(grep -m1 '^Failures:' "$log" | awk '{print $2}')
  er=$(grep -m1 '^Errors:' "$log" | awk '{print $2}')
  if [ $rc = 124 ] || [ $rc = 137 ]; then st=timeout   # 137: killed 10 s after TERM
  elif [ -z "$ran" ]; then if grep -q 'RuntimeError\|Aborted\|worker sent an error\|Segmentation' "$log"; then st=crash; else st=noresult; fi
  elif [ "${fl:-0}" = 0 ] && [ "${er:-0}" = 0 ]; then st=ok
  else st=fail; fi
  echo "$g,$st,${ran:-},${asr:-},${fl:-},${er:-},$((t1-t0))"
}
export -f one
# serialise per directory (tests create temp files in their own directory)
awk -F/ '{d=$0; sub(/\/[^\/]*$/,"",d); print d}' "$OUT/groups.txt" | sort -u > "$OUT/dirs.txt"
run_dir() { grep -E "^$1/[^/]+$" "$OUT/groups.txt" | while read -r g; do
  grep -q "^$g," "$OUT/results.csv" || one "$g"; done; }
export -f run_dir
[ -s "$OUT/results.csv" ] || echo "group,status,ran,assertions,failures,errors,seconds" > "$OUT/results.csv"
xargs -P "$JOBS" -I{} bash -c 'run_dir "$@"' _ {} < "$OUT/dirs.txt" >> "$OUT/results.csv"
while read -r g; do grep -q "^$g," "$OUT/results.csv" || one "$g"; done < "$OUT/serial.txt" >> "$OUT/results.csv"
awk -F, 'NR>1{n++; s[$2]++; ran+=$3; f+=$5; e+=$6} END{printf "groups %d:", n; for(k in s) printf " %s=%d", k, s[k]; printf " | tests %d failures %d errors %d\n", ran, f, e}' "$OUT/results.csv"

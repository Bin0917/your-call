#!/usr/bin/env bash
# Plain-shell test runner: sources tests/*.test.sh, runs every test_* function
# in a fresh temp dir exported as CLAUDE_PROJECT_DIR.
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$TESTS_DIR")"
export ROOT
FAILS_FILE="$(mktemp)"
trap 'rm -f "$FAILS_FILE"' EXIT

fail() { echo "$1" >> "$FAILS_FILE"; }
assert_eq() { [ "$1" = "$2" ] || fail "$3 (expected [$1], got [$2])"; }
assert_contains() { case "$1" in *"$2"*) ;; *) fail "$3 (no [$2] in [$1])" ;; esac; }
assert_file_absent() { [ ! -e "$1" ] || fail "file exists: $1"; }
assert_exit() { # CODE MSG -- cmd...
  local want="$1" msg="$2"; shift 3
  "$@" >/dev/null 2>&1
  local got=$?
  [ "$got" -eq "$want" ] || fail "$msg (expected exit $want, got $got)"
}

for f in "$TESTS_DIR"/*.test.sh; do . "$f"; done

passed=0; failed=0
for t in $(declare -F | awk '$3 ~ /^test_/ {print $3}'); do
  dir="$(mktemp -d)"
  : > "$FAILS_FILE"
  err="$( ( cd "$dir" && CLAUDE_PROJECT_DIR="$dir" && export CLAUDE_PROJECT_DIR && "$t" ) 2>&1 >/dev/null; echo "rc=$?" )"
  rm -rf "$dir"
  rc="${err##*rc=}"; err="$(printf '%s' "${err%rc=*}" | head -n3 | tr '\n' ' ')"
  [ "$rc" -eq 0 ] || fail "test exited $rc: $err"
  if [ -s "$FAILS_FILE" ]; then
    echo "FAIL $t: $(tr '\n' ';' < "$FAILS_FILE")"; failed=$((failed + 1))
  else
    echo "PASS $t"; passed=$((passed + 1))
  fi
done
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]

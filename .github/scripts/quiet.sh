#!/bin/bash
# Runs a build or test command and prints its errors and test totals only. Compiler output quotes
# source lines, and those may be Apple's.
#
#   .github/scripts/quiet.sh <command> [arguments]
set -uo pipefail

log="$(mktemp)"
"$@" > "$log" 2>&1
status=$?
grep -E "^/.*: (fatal )?error: |^([a-z]+: )?error: |^ld: |^Test Case .* failed |^\*\* .* \*\*$" "$log" | sort -u | head -n 60
grep -E "^[[:space:]]*Executed [0-9]+ tests?," "$log" | tail -n 1
rm -f "$log"
echo "exit $status"
exit $status

#!/usr/bin/env bash
# Every swarm benchmark test, in order (about 25 minutes; Mojo builds, no API calls).
# Run: evolve/swarm/run.sh bash evolve/swarm/test_all.sh   (log: evolve/swarm/.build/final-suite.log)
cd "$(dirname "$0")"
L=.build/final-suite.log
: > "$L"
status=0
for t in test_review_fixes.py test_record.py test_contract.py test_reference.py test_judge.py test_swarm.py; do
    echo "== $t" >> "$L"
    python3 "$t" >> "$L" 2>&1
    rc=$?
    echo "exit $rc" >> "$L"
    [ $rc -ne 0 ] && status=1
    grep -q "^FAIL" "$L" && status=1
done
grep -E "^(==|ok|FAIL|exit|AssertionError|Traceback)" "$L"
exit $status

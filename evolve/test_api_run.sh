#!/usr/bin/env bash
# Dry-run checks of how api_run.py groups units and assembles knowledge packs (sends nothing).
set -u
cd "$(dirname "$0")/.."
fail=0
run() { python3 evolve/api_run.py 6 test --model deepseek/deepseek-v4.1-flash --dry-run "$@" 2>&1; }
expect() { # label, output, python condition on `o` (the output text)
  if python3 -c "import sys; o=sys.argv[1]; sys.exit(0 if ($3) else 1)" "$2"; then echo "ok   $1"; else echo "FAIL $1"; echo "$2" | head -5; fail=1; fi
}
o=$(run --mode batch)
expect "no packs: only base rules, two language groups" "$o" "o.count('packs=[]') == 2 and 'group rust' in o and 'group cpp' in o"
o=$(run --mode batch --pack-core --pack-lang)
expect "both packs: each group carries only its own language pack" "$o" \
  "[l for l in o.splitlines() if l.startswith('group rust')][0].count('from-rust.md') == 1 and 'from-cpp.md' not in [l for l in o.splitlines() if l.startswith('group rust')][0] and 'from-cpp.md' in [l for l in o.splitlines() if l.startswith('group cpp')][0] and 'from-rust.md' not in [l for l in o.splitlines() if l.startswith('group cpp')][0]"
o=$(run --units codegen_py --pack-core --pack-lang)
expect "one Rust unit: one group, no C++ pack" "$o" "o.count('group ') == 1 and 'from-cpp.md' not in o"
o=$(run --units levenshtein --teach)
expect "--teach is both packs" "$o" "'mojo-core.md' in o and 'from-cpp.md' in o"
exit $fail

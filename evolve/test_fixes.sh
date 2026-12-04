#!/usr/bin/env bash
# Tests for the review fixes (important findings 1-5). Free: no OpenRouter calls.
set -u
cd "$(dirname "$0")/.."
fail=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

# 2: the repair prompt leads with the crash, then the failing lines.
t "repair text leads with run_error" "python3 -c \"
import sys; sys.path.insert(0, 'evolve'); sys.argv = ['x']
import api_run
r = {'compiles': True, 'candidate': 'x' * 3000, 'run_error': 'exit 134: boom', 'fails': [{'line': 1, 'want': '2', 'got': None}]}
t = api_run.failure_text(r)
assert t.startswith('exit 134: boom') and 'want' in t.splitlines()[1] and 'xxxx' not in t, t
\""

# 3: candidates build without fused multiply-add, like the g++ oracle.
t "Mojo build uses --fp-mode contract=off" "grep -q 'contract=off' evolve/eval_cpp.py && python3 -c \"
src = open('evolve/eval_cpp.py').read(); i = src.index('mojo\\\", \\\"build'); assert 'contract=off' in src[i:i + 300]\""

# 4: a stale expected.txt is rebuilt when the C++ sources change.
d=evolve/cpp_units/parse_positive
cp "$d/expected.txt" /tmp/exp.bak 2>/dev/null; cp "$d/expected.sha" /tmp/sha.bak 2>/dev/null
printf 'junk\n' > "$d/expected.txt"; printf 'old\n' > "$d/expected.sha"
t "stale expected.txt is rebuilt" "python3 evolve/eval_cpp.py parse_positive $d/ref.mojo | python3 -c \"import json,sys; r=json.loads(sys.stdin.read().splitlines()[-1]); assert r['passed'] == r['total'] == 9, r\""

# 1 and 5: collect.py marks first_try_build unknown for repaired API runs recorded before the fix,
# and computes Pareto fronts within one unit set only.
python3 evolve/collect.py >/dev/null
t "first_try_build unknown for repaired runs before the fix" "python3 -c \"
import json; d = json.load(open('evolve/runs.json')); i = [x for x in d['individuals'] if x['generation'] == 6 and x['id'] == 'A3'][0]
assert i['kpis']['first_try_build'] is None, i['kpis']['first_try_build']\""
t "Pareto fronts per unit set" "python3 -c \"
import json; d = json.load(open('evolve/runs.json')); a = [x for x in d['individuals'] if x['generation'] == 6 and x['id'] == 'A1'][0]
assert a['kpis']['pareto_group'] == 'cpp+rust: Triangle,codegen_batch,codegen_py,levenshtein,mcp_prompts,parse_positive', a['kpis'].get('pareto_group')
assert a['kpis']['pareto'] is True\""
exit $fail

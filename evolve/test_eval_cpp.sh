#!/usr/bin/env bash
# Checks the C++ judge: each reference passes fully, a wrong stub builds but fails, an empty file fails to build.
set -u
cd "$(dirname "$0")/.."
T=$(mktemp -d)
fail=0
check() { # name file python-condition label
  local out; out=$(python3 evolve/eval_cpp.py "$1" "$2" | tail -1)
  if python3 -c "import json,sys; r=json.loads(sys.argv[1]); sys.exit(0 if ($3) else 1)" "$out"; then
    echo "ok   $1 $4"
  else
    echo "FAIL $1 $4: ${out:0:300}"; fail=1
  fi
}
printf 'def levenshtein(a: String, b: String) -> Int:\n    return 0\n' > "$T/levenshtein.mojo"
printf 'def parse_positive(n: Int) raises -> Int:\n    return n\n' > "$T/parse_positive.mojo"
printf '@fieldwise_init\nstruct Triangle(Copyable, Movable):\n    var ax: Float64\n    var ay: Float64\n    var bx: Float64\n    var by: Float64\n    var cx: Float64\n    var cy: Float64\n\n    def area(self) -> Float64:\n        return 1.0\n\n    def perimeter(self) -> Float64:\n        return 1.0\n' > "$T/Triangle.mojo"
: > "$T/empty.mojo"
for n in levenshtein Triangle parse_positive; do
  check "$n" "evolve/cpp_units/$n/ref.mojo" "r['compiles'] and r['total'] > 0 and r['passed'] == r['total']" "reference passes"
  check "$n" "$T/$n.mojo" "r['compiles'] and r['passed'] < r['total']" "wrong stub fails cases"
  check "$n" "$T/empty.mojo" "not r['compiles'] and r.get('build_error')" "empty file fails to build"
done
rm -rf "$T"
exit $fail

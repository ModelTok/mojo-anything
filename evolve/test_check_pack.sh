#!/usr/bin/env bash
# Tests for check_pack.py (GEPA's fact check). Free: builds only.
set -u
cd "$(dirname "$0")/.."
fail=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
ok() { python3 evolve/check_pack.py "$1" | python3 -c "import json,sys; r=json.loads(sys.stdin.read()); assert r['ok'] is $2 and r['examples'] $3, r"; }
d=$(mktemp -d)

t "seed pack: its one example builds" "ok evolve/knowledge/from-cpp.md True '== 1'"

printf 'Rules:\n- use m.get(k, 0)\n\nMojo 1.2:\ndef f() -> Int:\n    return "s"\n' > "$d/bad.md"
t "a type error in an example fails" "ok $d/bad.md False '== 1'"

printf 'Facts only, with `m.get(k, 0)` inline.\n' > "$d/facts.md"
t "a facts-only pack passes with no examples" "ok $d/facts.md True '== 0'"

printf 'Examples:\nstruct A(Copyable, Movable):\n    var x: Int\n\n    def get(self) -> Int:\n        return self.x\n\nTrait example:\ntrait T(Copyable, Movable):\n    def call(self) -> Int:\n        ...\n' > "$d/two.md"
t "examples under other headings are found and built" "ok $d/two.md True '== 2'"

printf 'C++:\nstruct A {\n    int x;\n};\n' > "$d/cpp.md"
t "C++ code is not taken for Mojo" "ok $d/cpp.md True '== 0'"

t "GEPA run 1's pack: its examples are found" "ok evolve/gepa/from-cpp.gepa1.md True '>= 2' || ok evolve/gepa/from-cpp.gepa1.md False '>= 2'"
rm -rf "$d"
exit $fail

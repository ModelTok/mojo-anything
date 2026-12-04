#!/usr/bin/env bash
# F3: build both sides to wasm64 and fuzz them in one Node runtime, bit for bit.
# C++: clang 22 --target=wasm64 -O1 -ffp-contract=off. Mojo: the repo's wasm route
# (mojo --emit llvm -O3 --target-cpu x86-64, retargeted to wasm64, clang 22 -O3), with
# --fp-mode contract=off. libm imports come from the host (Math.pow/Math.exp) for both.
# Use: f3.sh [N]   (default N = 1000000 inputs per function and side pair)
set -u
N=${1:-1000000}
D=evolve/whole/feasibility/f1-f3
W=$D/work
BIN=$HOME/github/mojo-wasm/.pixi/envs/default/bin
mkdir -p $W/wasm
: > $W/f3-build.log
link() { $BIN/wasm-ld -mwasm64 --no-entry --export="ep_$(basename "$2" | cut -d. -f1)" --allow-undefined -o "$2" "$1" >>$W/f3-build.log 2>&1; }
for tag in orig mut; do
  for f in $W/cpp/*.$tag.cpp; do
    b=$(basename $f .cpp)
    $BIN/clang -x c++ -std=c++20 -O1 -ffp-contract=off -fno-exceptions --target=wasm64-unknown-unknown \
      -nostdlib -c -o $W/wasm/$b.cpp.o $f >>$W/f3-build.log 2>&1 && link $W/wasm/$b.cpp.o $W/wasm/$b.cpp.wasm \
      || echo "CPPFAIL $b" >>$W/f3-build.log
  done
  for f in $W/mojo/*.$tag.mojo; do
    b=$(basename $f .mojo)
    pixi run -q mojo build --emit llvm -O3 --fp-mode contract=off --target-cpu x86-64 -o $W/wasm/$b.x86.ll $f >>$W/f3-build.log 2>&1 \
      && python3 $D/retarget.py $W/wasm/$b.x86.ll $W/wasm/$b.wasm64.ll >>$W/f3-build.log 2>&1 \
      && $BIN/clang --target=wasm64-unknown-unknown -O3 -nostdlib -Wno-override-module -c -o $W/wasm/$b.mojo.o $W/wasm/$b.wasm64.ll >>$W/f3-build.log 2>&1 \
      && link $W/wasm/$b.mojo.o $W/wasm/$b.mojo.wasm || echo "MOJOFAIL $b" >>$W/f3-build.log
  done
done
grep FAIL $W/f3-build.log
python3 - "$W" "$N" "$D" <<'EOF' | tee $W/f3-results.txt
import json, subprocess, sys
W, N, D = sys.argv[1], sys.argv[2], sys.argv[3]
for f in json.load(open(f"{W}/funcs.json")):
    n = f["name"]; ret = "bool" if f["ret"] == "bool" else "f64"
    # control: the C++ original against the Mojo mutant
    for tag in ("orig", "mut"):
        r = subprocess.run(["node", f"{D}/fuzz.cjs", f"{W}/wasm/{n}.orig.cpp.wasm", f"{W}/wasm/{n}.{tag}.mojo.wasm",
                            "ep_" + n, str(f["nargs"]), ret, N, "7"], capture_output=True, text=True)
        print(tag, (r.stdout.strip() or r.stderr.strip()[-300:]))
EOF

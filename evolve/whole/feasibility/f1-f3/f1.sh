#!/usr/bin/env bash
# F1: emit unoptimised IR for both sides of the 20 functions and their mutants.
# Run from the repository root through evolve/whole/run.sh.
set -u
D=evolve/whole/feasibility/f1-f3
W=$D/work
CLANG=$HOME/github/mojo-wasm/.pixi/envs/default/bin/clang
python3 $D/gen.py $W || exit 1
mkdir -p $W/ir
: > $W/f1-build.log
for f in $W/cpp/*.cpp; do
  b=$(basename $f .cpp)
  $CLANG -x c++ -std=c++20 -O0 -Xclang -disable-O0-optnone -ffp-contract=off -fno-exceptions \
    --target=x86_64-unknown-linux-gnu -S -emit-llvm -o $W/ir/$b.cpp.ll $f >>$W/f1-build.log 2>&1 \
    || echo "CPPFAIL $b" >>$W/f1-build.log
done
for f in $W/mojo/*.mojo; do
  b=$(basename $f .mojo)
  pixi run -q mojo build --emit llvm --fp-mode contract=off --target-cpu x86-64 -O0 \
    -o $W/ir/$b.mojo.ll $f >>$W/f1-build.log 2>&1 || echo "MOJOFAIL $b" >>$W/f1-build.log
done
grep -c FAIL $W/f1-build.log

#!/usr/bin/env bash
# Rebuild one Mojo function for wasm64 and fuzz it against the C++ original: refuzz.sh NAME NARGS RET [N]
set -eu
n=$1; D=evolve/whole/feasibility/f1-f3; W=$D/work; BIN=$HOME/github/mojo-wasm/.pixi/envs/default/bin; b=$n.orig
pixi run -q mojo build --emit llvm -O3 --fp-mode contract=off --target-cpu x86-64 -o $W/wasm/$b.x86.ll $W/mojo/$b.mojo
python3 $D/retarget.py $W/wasm/$b.x86.ll $W/wasm/$b.wasm64.ll
$BIN/clang --target=wasm64-unknown-unknown -O3 -nostdlib -Wno-override-module -c -o $W/wasm/$b.mojo.o $W/wasm/$b.wasm64.ll
$BIN/wasm-ld -mwasm64 --no-entry --export=ep_$n --allow-undefined -o $W/wasm/$b.mojo.wasm $W/wasm/$b.mojo.o
node $D/fuzz.cjs $W/wasm/$b.cpp.wasm $W/wasm/$b.mojo.wasm ep_$n $2 $3 ${4:-1000000} 7

#!/usr/bin/env bash
# F2: normalise both sides with the same opt passes, then ask alive-tv whether the Mojo function
# (tgt) refines the C++ one (src), for the stored body and for its +->- mutant.
# clang -O0 marks every function `noinline`; that attribute is removed from the C++ IR first,
# or std::abs/std::clamp/sign stay as calls Alive2 cannot see into (run 1: neq and SafeDivide
# were "refuted" for that reason alone).
# Passes: always-inline,inline,sroa,early-cse,simplifycfg,instcombine. None of them changes FP
# results without fast-math flags, and neither side carries any (f1_check.py).
# Use: f2.sh [name ...]   (default: all 20)
set -u
D=evolve/whole/feasibility/f1-f3
W=$D/work
OPT=$HOME/alive-build/llvm-build/bin/opt
ALIVE=$HOME/alive-build/alive2-build/alive-tv
PASSES='always-inline,inline,sroa,early-cse,simplifycfg,instcombine'
mkdir -p $W/norm $W/alive
names="$*"
[ -z "$names" ] && names=$(python3 -c "import json;print(' '.join(f['name'] for f in json.load(open('$W/funcs.json'))))")
for n in $names; do
  for side in orig.cpp orig.mojo mut.mojo; do
    sed -E '/^attributes #/s/\bnoinline\b//' $W/ir/$n.$side.ll | $OPT -S -passes="$PASSES" -o $W/norm/$n.$side.ll \
      || echo "OPTFAIL $n.$side"
  done
  for tag in orig mut; do
    timeout 600 $ALIVE --smt-to=60000 --disable-undef-input $W/norm/$n.orig.cpp.ll $W/norm/$n.$tag.mojo.ll >$W/alive/$n.$tag.txt 2>&1
    echo "$n $tag $(python3 $D/f2_verdict.py $W/alive/$n.$tag.txt)"
  done
done

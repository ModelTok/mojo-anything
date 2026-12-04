#!/usr/bin/env bash
cd ~/github/mojo-anything/evolve/whole/.build/skeleton
M="pixi run --manifest-path $HOME/github/mojo-anything/pixi.toml mojo"
printf 'from ep import *\n\n\ndef main() raises:\n    var s = EnergyPlusData()\n    print(s.dataStrGlobals is not None)\n' > main_state.mojo
start=$(date +%s); $M build --Werror --fp-mode contract=off -I . main_state.mojo -o main_state > state.log 2>&1
echo "construct EnergyPlusData: exit $? in $(( $(date +%s) - start )) s, $(grep -c ' error: ' state.log) errors"
grep ' error: ' state.log | sed 's/.*error: //' | sed "s/'[^']*'/'X'/g" | sort | uniq -c | sort -rn | head -8
[ -x main_state ] && ./main_state
start=$(date +%s); $M package pkgtest/epbad -o pkgtest/epbad.mojoc > pkg.log 2>&1
echo "mojo package with injected error: exit $? in $(( $(date +%s) - start )) s, $(grep -c ' error: ' pkg.log) errors"; grep -m2 ' error: ' pkg.log

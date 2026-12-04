#!/usr/bin/env bash
# Does the skeleton build really type-check? (1) construct EnergyPlusData in main; (2) inject an error.
cd ~/github/mojo-anything/evolve/whole/.build/skeleton
B="pixi run --manifest-path $HOME/github/mojo-anything/pixi.toml mojo build --Werror --fp-mode contract=off -I ."
printf 'from ep import *\n\n\ndef main() raises:\n    var s = EnergyPlusData()\n    print(len(s.dataStrGlobals.value().ProgramPath) if s.dataStrGlobals else -1)\n' > main_state.mojo
start=$(date +%s); $B main_state.mojo -o main_state > state.log 2>&1; echo "construct EnergyPlusData: exit $? in $(( $(date +%s) - start )) s, $(grep -c ' error: ' state.log) errors"
grep ' error: ' state.log | sed 's/.*error: //' | sed "s/'[^']*'/'X'/g" | sort | uniq -c | sort -rn | head -12
[ -x main_state ] && ./main_state
cp ep.mojo ep_bad.mojo
python3 - <<'PY'
import re
s = open("ep_bad.mojo").read()
s = s.replace('raise Error("not ported:', 'return "oops"\n    raise Error("not ported:', 1)
open("ep_bad.mojo", "w").write(s)
PY
printf 'from ep_bad import *\n\n\ndef main():\n    pass\n' > main_bad.mojo
$B main_bad.mojo -o main_bad > bad.log 2>&1; echo "injected error: exit $?, $(grep -c ' error: ' bad.log) errors"; grep -m2 ' error: ' bad.log

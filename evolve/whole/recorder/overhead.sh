#!/usr/bin/env bash
# Run time of the plain and the instrumented energyplus with recording off (REC_OUT unset), 3 runs
# each, on one prepared input (runs.py prepares .build/rec/runs/<name>/<name>.idf).
set -euo pipefail
name=${1:-5ZoneAirCooled}
R=~/github/mojo-anything/evolve/whole/.build/rec/runs/$name
W=~/github/EnergyPlus/weather/USA_IL_Chicago-OHare.Intl.AP.725300_TMY3.epw
for bin in ~/github/EnergyPlus/build-full/Products/energyplus ~/github/ep-rec/build/Products/energyplus; do
  for i in 1 2 3; do
    d=$(mktemp -d)
    s=$(date +%s.%N)
    "$bin" -w "$W" -d "$d" "$R/$name.idf" > /dev/null 2>&1
    e=$(date +%s.%N)
    echo "$bin run $i: $(echo "$e - $s" | bc) s"
    rm -rf "$d"
  done
done

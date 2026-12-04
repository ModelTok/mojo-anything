#!/usr/bin/env bash
# Inputs for a whole-EnergyPlus recording estimate.
E=~/github/EnergyPlus
echo "example IDFs: $(ls $E/testfiles/*.idf 2>/dev/null | wc -l)"
echo "unit test files: $(ls $E/tst/EnergyPlus/unit/*.cc 2>/dev/null | wc -l)"
echo "unit tests: $(grep -hE '^(TEST_F|TEST)\(' $E/tst/EnergyPlus/unit/*.cc 2>/dev/null | wc -l)"
ls -d $E/build* 2>/dev/null
cd ~/github/mojo-anything/evolve/swarm
for s in extended_hi csv_parser idf_parser; do
  echo "== $s"
  wc -l slices/$s/inputs.cpp | cut -d' ' -f1 | sed 's/^/inputs.cpp lines: /'
  du -sh slices/$s/cases 2>/dev/null
  ls slices/$s/cases | wc -l | sed 's/^/case files: /'
  cat slices/$s/cases/*.jsonl 2>/dev/null | wc -l | sed 's/^/cases: /'
done
ls slices/*/ | head -30

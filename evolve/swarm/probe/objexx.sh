#!/usr/bin/env bash
# How big ObjexxFCL is and how much of EnergyPlus uses it.
E=~/github/EnergyPlus
O=$E/third_party/ObjexxFCL/src/ObjexxFCL
echo "files: $(ls $O | wc -l)"
echo "lines: $(cat $O/* | wc -l)"
ls $O | sed 's/\..*//' | sort -u | tr '\n' ' '; echo
S=$E/src/EnergyPlus
echo "EnergyPlus files including ObjexxFCL: $(grep -rl 'ObjexxFCL/' $S | wc -l) of $(ls $S/*.cc $S/*/*.cc 2>/dev/null | wc -l) .cc"
for t in Array1D Array2D Array3D Array4D Array1S Array1A Array2S MArray1 Optional Array1D_bool Fmath gio string.functions EPVector; do
  echo "$t: $(grep -rhow "$t" $S | wc -l)"
done
echo "1-based index calls like x(i): sample"
grep -rhoE "\b(Array[1-4]D)<[A-Za-z_:]+>" $S | sort | uniq -c | sort -rn | head -8

#!/usr/bin/env bash
# Lines of C and C++ in each vendored library of EnergyPlus, and in EnergyPlus itself.
cd ~/github/EnergyPlus/third_party || exit 1
for d in */; do
  n=$(find "$d" -type f \( -name '*.c' -o -name '*.cc' -o -name '*.cpp' -o -name '*.cxx' -o -name '*.h' -o -name '*.hh' -o -name '*.hpp' \) -not -path '*/test*' -print0 | xargs -0 cat 2>/dev/null | wc -l)
  printf '%-28s %s\n' "$d" "$n"
done | sort -k2 -n -r
echo "EnergyPlus src: $(find ../src/EnergyPlus -type f \( -name '*.cc' -o -name '*.hh' \) -print0 | xargs -0 cat | wc -l)"

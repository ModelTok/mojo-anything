#!/usr/bin/env bash
echo "cores: $(nproc)"
for t in gfortran g++ clang cmake ninja python3 python3-config ccache; do printf '%-15s %s\n' "$t" "$(command -v $t || echo missing)"; done
dpkg -l 2>/dev/null | awk '/gfortran|python3-dev|libpython3.12-dev|ninja-build/ {print $2, $3}'
ls ~/.pixi/bin 2>/dev/null | head
grep -E '^(CMAKE_GENERATOR|CMAKE_MAKE_PROGRAM|CMAKE_BUILD_TYPE|CMAKE_CXX_COMPILER):' ~/github/EnergyPlus/build/CMakeCache.txt
tail -3 ~/github/EnergyPlus/build-ninja.log

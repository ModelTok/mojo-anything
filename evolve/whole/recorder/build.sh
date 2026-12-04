#!/usr/bin/env bash
# Configure (once) and build the instrumented energyplus from ~/github/ep-rec/tree into ~/github/ep-rec/build.
# Flags as ~/github/ep-full/configure.sh (Release, g++ 13, -ffp-contract=off from the project), except
# BUILD_TESTING=OFF. The version hash comes from the tree's cmake/Version.cmake (set by gen.py: the
# tree is a git export without .git).
set -euo pipefail
T=~/github/ep-rec/tree
B=~/github/ep-rec/build
ENV=~/github/ep-full/.pixi/envs/default
export PATH="$ENV/bin:$PATH"
if [ ! -f "$B/build.ninja" ]; then
  cmake -S "$T" -B "$B" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER=/usr/bin/gcc -DCMAKE_CXX_COMPILER=/usr/bin/g++ \
    -DCMAKE_Fortran_COMPILER="$ENV/bin/gfortran" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
    -DBUILD_TESTING=OFF -DBUILD_FORTRAN=ON -DLINK_WITH_PYTHON=ON \
    -DPython3_ROOT_DIR="$ENV" -DPython_ROOT_DIR="$ENV" \
    > "$B.configure.log" 2>&1 || { tail -30 "$B.configure.log"; exit 1; }
  echo configured
fi
cmake --build "$B" --target energyplus -j "${JOBS:-16}" -- -k 0 > "$B.log" 2>&1 || { grep -E "error|FAILED" "$B.log" | head -40; exit 1; }
echo built
ls -la "$B/Products/energyplus"*

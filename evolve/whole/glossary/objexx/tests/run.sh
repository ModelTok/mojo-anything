#!/usr/bin/env bash
# Build every ported unit test with the flags the EnergyPlus Mojo port uses and run it.
# Use: bash tests/run.sh [test_name ...]   (from evolve/whole/glossary/objexx)
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
tests=("$@")
if [ ${#tests[@]} -eq 0 ]; then
  tests=($(cd tests && ls test_*.mojo | sed 's/\.mojo$//'))
fi
fail=0
for t in "${tests[@]}"; do
  if ! ./mojo.sh build --Werror --fp-mode contract=off -I . -I tests "tests/$t.mojo" -o "build/$t" > "build/$t.log" 2>&1; then
    echo "BUILD FAILED: $t"; grep -v '^\s*$' "build/$t.log" | head -30; fail=1; continue
  fi
  if ! "./build/$t"; then echo "RUN FAILED: $t"; fail=1; fi
done
exit $fail

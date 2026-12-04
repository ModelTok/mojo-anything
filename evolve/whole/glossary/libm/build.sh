#!/usr/bin/env bash
# Build the Mojo port as a shared library and the C oracle driver, then run the driver.
# Use: bash build.sh [function ...]   (no names: every function)
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
pixi run --manifest-path "$HOME/github/mojo-anything" mojo build --Werror --fp-mode contract=off \
    --emit shared-lib exports.mojo -o build/libm_mojo.so
# The port must not call into any C library for its maths.
if nm -D --undefined-only build/libm_mojo.so | grep -E ' (sin|cos|tan|exp|log|pow|fma|sqrt|floor|ceil|round|trunc|rint|atan|asin|acos|erf|tanh|fmod)'; then
    echo "libm_mojo.so imports a libm function" >&2
    exit 1
fi
gcc -O1 -fno-builtin -ffp-contract=off -o build/test_libm test_libm.c -lm -ldl
./build/test_libm "$@"

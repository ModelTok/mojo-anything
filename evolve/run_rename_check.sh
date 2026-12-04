#!/usr/bin/env bash
# Regenerate the rename maps, then round-trip every C++ reference port through --rename.
set -eo pipefail
export PATH="$HOME/.local/bin:$HOME/.pixi/bin:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:/bin"
cd "$HOME/github/mojo-anything"
uv run --no-project --with libclang==18.1.1 python evolve/rename_units.py | tail -4
grep -c '"Triple"' evolve/rename/Triple.json || true
python3 evolve/test_rename.py "$@" 2>&1 | tail -25

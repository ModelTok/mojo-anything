#!/usr/bin/env bash
# Run a command from the repository root with the toolchains on PATH (pixi, uv, cargo).
export PATH="$HOME/.local/bin:$HOME/.pixi/bin:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:/bin"
cd "$HOME/github/mojo-anything"
exec bash -c "$*"

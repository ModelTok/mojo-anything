#!/usr/bin/env bash
# Run a command from the repository root with the toolchains on PATH (pixi, uv, the ep-full env).
# Use: wsl -d Ubuntu-24.04 --exec bash /home/bart/github/mojo-anything/evolve/whole/run.sh '<command>'
export PATH="$HOME/.local/bin:$HOME/.pixi/bin:/usr/local/bin:/usr/bin:/bin"
cd "$HOME/github/mojo-anything"
exec bash -c "$*"

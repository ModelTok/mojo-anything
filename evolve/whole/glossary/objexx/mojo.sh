#!/usr/bin/env bash
# Run the pinned Mojo (1.2.0) from the mojo-anything pixi environment: mojo.sh <args...>
exec pixi run --manifest-path "$HOME/github/mojo-anything/pixi.toml" mojo "$@"

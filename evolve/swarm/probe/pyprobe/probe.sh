#!/usr/bin/env bash
# Does the pinned Mojo run plain Python itself, and what does its Python interop load?
cd ~/github/mojo-anything
export PATH="$HOME/.pixi/bin:$HOME/.local/bin:$PATH"
P=evolve/swarm/probe/pyprobe
pixi run mojo --version
echo "== mojo run plain.py"
pixi run mojo run $P/plain.py 2>&1 | head -8
cp $P/plain.py $P/plain_as.mojo
echo "== mojo run plain_as.mojo (same Python source, .mojo extension)"
pixi run mojo run $P/plain_as.mojo 2>&1 | head -8
cat > $P/interop.mojo <<'EOF'
from std.python import Python

def main() raises:
    var sys = Python.import_module("sys")
    print(sys.executable, sys.version)
    var b = Python.import_module("builtins")
    print(b.eval("sum(x * x for x in range(10))"))
EOF
echo "== Python interop"
pixi run mojo run $P/interop.mojo 2>&1 | head -8

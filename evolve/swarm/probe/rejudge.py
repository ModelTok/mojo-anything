import json, os, sys

SW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, SW)
import judge  # noqa: E402

run, name = sys.argv[1], sys.argv[2]
files = judge.load_dir(os.path.join(SW, "..", run, "chunks"))
r = judge.judge(name, files, isolated_too=True)
for k, v in sorted(r["build_errors"].items()):
    print("=====", k)
    print(v[:700])

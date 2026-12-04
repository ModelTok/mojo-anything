"""Second gate stage: `mojo package` does not instantiate generic calls (List iteration of a
non-Copyable element passed it; probe/elab), and a reference (`_ = f`) does not either. Guarded
calls do: main calls every filled function with default arguments behind a condition that never
holds at run time. An instantiation failure stops the build at the first one, so the loop drops the
failing function and builds again.

    python3 evolve/whole/elab.py [--save]     # checks bodies.json; --save drops the failures
"""
import json, os, re, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill, replay, replaygen  # noqa: E402

B = fill.B
W = os.path.join(B, "elab")


def caller(fid, fn, g):
    """`def _e_<fid>() raises:` calling the function with default arguments, or None."""
    decl = fn["decl"].strip().splitlines()[-1]
    ps = replay.params_of(decl)
    lines, args = [f"def _e_{fid}() raises:"], []
    for conv, pn, pt in ps:
        if pn == "self":
            continue
        if pt is None:
            return None
        v = f"a{len(args)}"
        lines.append(f"    var {v} = {g.default(pt)}")
        args.append(f"{v}^" if conv == "var" else v)
    name = fn["mojo"].split(".")[-1]
    if fn["owner"] and "@staticmethod" not in fn["decl"]:
        lines.append(f"    var o = {fn['owner']}()")
        lines.append(f"    _ = o.{name}({', '.join(args)})")
    elif fn["owner"]:
        lines.append(f"    _ = {fn['owner']}.{name}({', '.join(args)})")
    else:
        lines.append(f"    _ = {name}({', '.join(args)})")
    return "\n".join(lines)


def build(pkg_root, fids, idx, g):
    os.makedirs(W, exist_ok=True)
    srcs, calls = [], []
    for k in fids:
        c = caller(k, idx["functions"][k], g)
        if c:
            srcs.append(c)
            calls.append(f"        _e_{k}()")
    main = ("from std.sys import argv\nfrom std.memory import OwnedPointer, ArcPointer\nfrom ep import *\n\n\n"
            + "\n\n\n".join(srcs) + "\n\n\ndef main() raises:\n    if len(argv()) > 100000:\n"
            + ("\n".join(calls) or "        pass") + "\n")
    open(os.path.join(W, "main.mojo"), "w").write(main)
    r = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(fill.REPO, "pixi.toml"), "mojo", "build",
                        "--fp-mode", "contract=off", "-I", pkg_root, os.path.join(W, "main.mojo"), "-o",
                        os.path.join(W, "elab")], capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def culprit(log, spans):
    """The F-id whose body or caller the first error names."""
    for l in log.splitlines():
        m = re.match(r"^(.+?):(\d+):\d+: (?:error|note)", l)
        if m and m.group(1).endswith("ep/__init__.mojo"):
            ln = int(m.group(2))
            for k, (lo, hi) in spans.items():
                if lo <= ln <= hi:
                    return k
    m = re.findall(r"_e_(F\d+)", log)
    return m[-1] if m else None


def main():
    idx = json.load(open(os.path.join(B, "skeleton_index.json")))
    store = json.load(open(os.path.join(B, "bodies.json")))
    root = os.path.join(W, "pkg")
    shutil.rmtree(root, ignore_errors=True)
    shutil.copytree(os.path.join(B, "skeleton", "pkg", "ep"), os.path.join(root, "ep"))
    base = open(os.path.join(B, "skeleton", "pkg", "ep", "__init__.mojo")).read()
    g = replaygen.Gen(idx)
    active, dropped, n = dict(store), {}, 0
    while True:
        n += 1
        t0 = time.time()
        text, spans = fill.splice(base, {k: v["body"] for k, v in active.items()}, idx)
        open(os.path.join(root, "ep", "__init__.mojo"), "w").write(text)
        rc, log = build(root, sorted(active, key=lambda k: int(k[1:])), idx, g)
        print(f"build {n}: rc {rc}, {time.time() - t0:.0f} s", flush=True)
        if rc == 0:
            break
        k = culprit(log, spans)
        if not k or k not in active:
            open(os.path.join(W, "unmapped.log"), "w").write(log)
            sys.exit(f"elaboration failed outside the filled bodies; see {W}/unmapped.log")
        dropped[k] = [l for l in log.splitlines() if "error" in l or "constraint" in l][:4]
        active.pop(k)
    print(f"elaboration clean: {len(active)} of {len(store)}; dropped {len(dropped)}")
    json.dump(dropped, open(os.path.join(B, "elab_dropped.json"), "w"), indent=1)
    if "--save" in sys.argv:
        import store as store_mod
        print("store now", store_mod.update(remove=list(dropped), why="elab drops"))


if __name__ == "__main__":
    main()

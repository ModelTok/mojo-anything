#!/usr/bin/env python3
"""Fitness of one candidate port of src/mcp_prompts.rs.

Usage: evolve/eval.py <candidate.mojo> [<agent tokens>]
Prints a JSON line: compiles, cases passed/total, pure-code lines and tokens, efficiency.
Reference answers come from the Phase 1 binary's own MCP server (prompts/list, prompts/get).
"""
import json, os, re, shutil, subprocess, sys, tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = os.path.join(REPO, "evolve", "cases_mcp_prompts.jsonl")
PHASE1 = os.path.join(REPO, "tool", "fallback", "mojo-anything")


def pure(text):
    text = re.sub(r'^\s*(""".*?"""|\'\'\'.*?\'\'\')\s*$', "", text, flags=re.S | re.M)
    return [l for l in text.splitlines() if l.strip() and not l.strip().startswith("#")]


def tokens(lines):
    return round(len("\n".join(lines) + "\n") / 3.5)


def reference(cases):
    init = {"jsonrpc": "2.0", "id": 0, "method": "initialize", "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "e", "version": "1"}}}
    msgs = [init]
    for i, c in enumerate(cases, 1):
        if c["method"] == "list":
            msgs.append({"jsonrpc": "2.0", "id": i, "method": "prompts/list"})
        else:
            msgs.append({"jsonrpc": "2.0", "id": i, "method": "prompts/get", "params": {"name": c["name"], "arguments": c["arguments"]}})
    out = subprocess.run([PHASE1, "mcp"], input="".join(json.dumps(m) + "\n" for m in msgs),
                         capture_output=True, text=True, timeout=60).stdout
    answers = {}
    for line in out.splitlines():
        r = json.loads(line)
        if r.get("id"):
            answers[r["id"]] = ("ok", json.dumps(r["result"], separators=(",", ":"), ensure_ascii=False)) if "result" in r else ("err", r["error"]["message"])
    return [answers[i] for i in range(1, len(cases) + 1)]


DRIVER = '''from std.sys import argv
from mojo_anything.mcp_prompts import list, get


def main() raises:
    var a = argv()
    if String(a[1]) == "list":
        print(list(), end="")
        return
    try:
        print("ok\\t" + get(String(a[2]), String(a[3])), end="")
    except e:
        print("err\\t" + String(e), end="")
'''


def main():
    cand = os.path.abspath(sys.argv[1])
    agent_tokens = int(sys.argv[2]) if len(sys.argv) > 2 else None
    code = pure(open(cand, encoding="utf-8").read())
    result = {"candidate": os.path.relpath(cand, REPO), "code_lines": len(code), "code_tokens": tokens(code)}
    cases = [json.loads(l) for l in open(CASES, encoding="utf-8")]
    want = reference(cases)
    work = tempfile.mkdtemp(prefix="evolve-")
    try:
        shutil.copytree(os.path.join(REPO, "tool", "src"), os.path.join(work, "src"))
        shutil.copy(cand, os.path.join(work, "src", "mojo_anything", "mcp_prompts.mojo"))
        open(os.path.join(work, "drv.mojo"), "w").write(DRIVER)
        b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                            "-I", os.path.join(work, "src"), os.path.join(work, "drv.mojo"), "-o", os.path.join(work, "drv")],
                           capture_output=True, text=True)
        result["compiles"] = b.returncode == 0
        passed, fails = 0, []
        if b.returncode == 0:
            for c, w in zip(cases, want):
                args = ["list"] if c["method"] == "list" else ["get", c["name"], json.dumps(c["arguments"], ensure_ascii=False)]
                got = subprocess.run([os.path.join(work, "drv")] + args, capture_output=True, text=True).stdout
                g = ("ok", got) if c["method"] == "list" else tuple(got.split("\t", 1)) if "\t" in got else ("crash", got)
                if tuple(g) == w:
                    passed += 1
                else:
                    fails.append({"case": c, "want": w[0] + ": " + w[1][:120], "got": g[0] + ": " + g[1][:120]})
        else:
            result["build_error"] = "\n".join([l for l in b.stderr.splitlines() if "error:" in l][:8]) or b.stderr[-600:]
        result["passed"] = passed
        result["total"] = len(cases)
        result["fails"] = fails
    finally:
        shutil.rmtree(work, ignore_errors=True)
    if agent_tokens:
        result["agent_tokens"] = agent_tokens
        result["efficiency_pct"] = round(100 * result["code_tokens"] / agent_tokens, 2)
    print(json.dumps(result, ensure_ascii=False))


main()

"""Fast checks (no Mojo build) for the final review's findings on the swarm benchmark.

Run in WSL: evolve/swarm/run.sh python3 evolve/swarm/test_review_fixes.py
"""
import copy, os, sys

SW = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SW)
import judge as J  # noqa: E402
import swarm  # noqa: E402


class Frozen(dict):
    def __setitem__(self, k, v):
        raise AssertionError(f"assemble wrote {k!r} into a shared chunk")

    def pop(self, *a):
        raise AssertionError("assemble popped from a shared chunk")


def assemble_leaves_chunks_alone():
    """Finding 1: isolated builds run assemble on one Slice's chunks from 6 threads at once."""
    S = J.Slice("csv_parser")
    chunks = [Frozen(c) for c in S.chunks]
    before = copy.deepcopy([dict(c) for c in chunks])
    J.C.assemble(chunks, S.reference(), S.header)
    assert [dict(c) for c in chunks] == before
    print("ok assemble_leaves_chunks_alone")


def stub_errors_are_not_a_raise():
    """Finding 2: a port's `not ported:` or replay miss must not pass a case where the C++ raised."""
    S = J.Slice("extended_hi")
    fid = next(iter(S.fns))
    case = dict(S.cases[fid][0], raised="std::runtime_error: bad")
    for msg in ("not ported: x", "replay: no recorded call of x matches", "panic in x: boom"):
        assert J.agree(S, S.fns[fid], case, {"raised": msg}) is not None, msg
    assert J.agree(S, S.fns[fid], case, {"raised": "Error: bad"}) is None
    print("ok stub_errors_are_not_a_raise")


def json_number_kinds_are_strict():
    """Finding 3: inside a Value result an int and a float differ (nlohmann keeps the kind)."""
    S = J.Slice("idf_parser")
    fid = "IdfParser::parse_number"
    case = next(c for c in S.cases[fid] if isinstance(S.resolve(c["out"]), int))
    out = S.resolve(case["out"])
    got = {"raised": None, "out": float(out), "args_after": S.resolve(case["args_after"]),
           "self_after": S.resolve(case["self_after"])}
    assert J.agree(S, S.fns[fid], case, got) is not None, "1.0 passed for the integer 1"
    assert J.agree(S, S.fns[fid], case, dict(got, out=out)) is None
    print("ok json_number_kinds_are_strict")


def final_agent_keeps_overloads_apart():
    """Finding 6: IdfParser.decode~1..4 must get four markers, each mapped to its own chunk."""
    S = J.Slice("idf_parser")
    failing = ["IdfParser::decode~1", "IdfParser::decode~2", "IdfParser::decode~4"]
    t = swarm.final_targets(S, failing)
    assert sorted(t.values()) == sorted(failing) and len(t) == 3, t
    print("ok final_agent_keeps_overloads_apart")


def extract_keeps_column0_comments_and_docstrings():
    """Finding 8: a column-0 comment or docstring line inside a def must not cut it short."""
    S = J.Slice("csv_parser")
    fid = "CsvParser::rtrim"
    code = ('@staticmethod\ndef rtrim(str: String) raises -> String:\n    """Trims.\n\nkept\n"""\n'
            '    var b = str.as_bytes()\n# a comment at column 0\n    return str\n')
    got = swarm.extract(S, fid, code)
    assert got is not None and "return str" in got and "kept" in got, got
    print("ok extract_keeps_column0_comments_and_docstrings")


def extract_restores_staticmethod():
    """Gens 1-2: agents dropped the contract's `@staticmethod` on methods without `self` (26 build
    failures, which repairs never fixed). extract puts it back when the contract has it, once."""
    S = J.Slice("csv_parser")
    bare = "def rtrim(str: String) raises -> String:\n    return str\n"
    for reply in (bare, "@staticmethod\n" + bare, "struct CsvParser:\n    " + bare.replace("\n    ", "\n        ")):
        got = swarm.extract(S, "CsvParser::rtrim", reply)
        assert got is not None and got.count("@staticmethod") == 1 and got.index("@staticmethod") < got.index("def rtrim"), got
    other = next(f for f, c in S.fns.items() if c["owner"] and "@staticmethod" not in c["signature"])
    name = swarm.C.ident(S.fns[other]["name"])
    got = swarm.extract(S, other, f"def {name}(self) raises:\n    pass\n")
    assert got is not None and "@staticmethod" not in got, got
    print("ok extract_restores_staticmethod")


if __name__ == "__main__":
    for t in (assemble_leaves_chunks_alone, stub_errors_are_not_a_raise, json_number_kinds_are_strict,
              final_agent_keeps_overloads_apart, extract_keeps_column0_comments_and_docstrings,
              extract_restores_staticmethod):
        try:
            t()
        except Exception as e:  # report every RED, not just the first
            print(f"FAIL {t.__name__}: {type(e).__name__}: {str(e)[:200]}")

"""fill.py with an optional idiom section in each prompt (A/B arm), without editing fill.py.

    python3 evolve/whole/fill_idioms.py <fill.py arguments> [--idioms]

With --idioms, every prompt gets "Statements of this kind already translated" with the C++ example and
Mojo translation of each top idiom (from .build/idioms.json, idioms_build.py) that the function's own
statements use. Without it, the run is plain fill.py, so both arms go through the same code.
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill  # noqa: E402

if "--idioms" in sys.argv:
    table = json.load(open(os.path.join(fill.B, "idioms.json")))
    plain_prompt = fill.prompt

    def prompt(fid, fn, cpp, idx, by_short, errors=None, previous=None):
        p, an = plain_prompt(fid, fn, cpp, idx, by_short, errors, previous)
        hs = [h for h in table["by_usr"].get(fn["usr"], []) if table["idioms"][h]["mojo"]]
        if hs:
            ex = "\n\n".join(f"C++:  {table['idioms'][h]['cpp']}\nMojo: {table['idioms'][h]['mojo']}" for h in hs)
            p = ("Statements of the kinds this function uses, already translated (examples from elsewhere in "
                 f"EnergyPlus; adapt the names):\n{ex}\n\n" + p)
        return p, an

    fill.prompt = prompt

if __name__ == "__main__":
    fill.main()

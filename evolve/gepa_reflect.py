#!/usr/bin/env python3
"""GEPA's reflection model, called from Windows through WSL so the OpenRouter key stays here.
Usage: evolve/gepa_reflect.py <model> <effort|default>  (prompt on stdin)
Prints one JSON line: {"text", "usage"}."""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from api_run import call  # noqa: E402

SYSTEM = ("You improve a knowledge pack: a short reference a cheap model reads before translating C++ to "
          "Mojo 1.2. Every line costs prompt tokens on every call, so keep it concise and keep only facts "
          "that fix the failures shown; state Mojo 1.2 facts exactly, never guess an API.")

model, effort = sys.argv[1], sys.argv[2]
# Temperature 0 and seed 0: the reflection model must accept them (gepa_cpp.py checks).
text, usage, finish = call(model, None if effort == "default" else effort, sys.stdin.read(), None,
                           {"max_tokens": 8000, "temperature": 0.0, "seed": 0}, (), SYSTEM)
print(json.dumps(dict(text=text, usage=usage, finish=finish)))

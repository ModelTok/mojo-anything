"""The one writer of .build/bodies.json. Scripts used to load the store at start and dump their
whole copy at the end, so a run that overlapped another undid its changes (2026-11-30: a fill run
with --no-store rewrote the store and erased 103 auto-fixed bodies and 8 drops). Every change now
goes through update(): lock, re-read the current file, apply only this caller's additions and
removals, write to a temp file and rename.
"""
import fcntl, json, os

PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build", "bodies.json")


def load():
    return json.load(open(PATH)) if os.path.exists(PATH) else {}


def update(add=None, remove=(), why=""):
    """Adds {id: entry} and removes ids against the store as it is now; returns the new size."""
    with open(PATH + ".lock", "w") as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        cur = load()
        for k in remove:
            cur.pop(k, None)
        cur.update(add or {})
        json.dump(cur, open(PATH + ".tmp", "w"), indent=0)
        os.replace(PATH + ".tmp", PATH)
        with open(PATH + ".log", "a") as log:
            log.write(json.dumps({"why": why, "added": len(add or {}), "removed": len(list(remove)), "size": len(cur)}) + "\n")
        return len(cur)

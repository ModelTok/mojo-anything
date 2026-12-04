"""Can a cheap classifier pick, per function, the model and setting that will pass? Leave-one-function-out.
Data: evolve/fill-points/{base,ft}.json (68 functions x 9 settings x 2 models). Features from the C++ text only.
    uv run --no-project --with scikit-learn --with numpy python3 router.py
"""
import json, os, re, sys
import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.ensemble import RandomForestClassifier

E = os.path.expanduser("~/github/mojo-anything/evolve")
sys.path.insert(0, f"{E}/whole")
import fill  # noqa: E402

pts = {m: json.load(open(f"{E}/fill-points/{m}.json")) for m in ("base", "ft")}
settings = list(pts["base"])
fns = sorted(pts["base"]["base"]["status"], key=lambda k: int(k[1:]))
configs = [(m, s) for m in pts for s in settings]
cost = {(m, s): pts[m][s]["seconds"] / len(fns) for m, s in configs}
Y = np.array([[pts[m][s]["status"].get(k) == "pass" for m, s in configs] for k in fns], dtype=int)

idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))["functions"]
PAT = {"for": r"\bfor\s*\(", "while": r"\bwhile\s*\(", "if": r"\bif\s*\(", "switch": r"\bswitch\b", "arrow": r"->",
       "scope": r"::", "std": r"\bstd::", "index": r"\[", "math": r"\b(pow|exp|log|sqrt|std::pow|std::exp)\b",
       "float": r"\d+\.\d*([eE][-+]?\d+)?", "call": r"\b\w+\s*\(", "return": r"\breturn\b", "state": r"\bstate\b",
       "ref": r"&\s*\w", "template": r"<\s*\w+\s*>", "string": r"\"", "throw": r"\b(throw|ShowSevere|ShowFatal)\w*"}


def feats(k):
    t = fill.cpp_text(idx[k])
    body = fill.cpp_body(t) or ""
    head = t.split("{", 1)[0]
    f = [np.log1p(len(t)), np.log1p(t.count("\n")), np.log1p(len(body)), head.count(",") + ("(" in head and ")" not in head.split("(", 1)[1][:1]),
         int(head.strip().startswith("void") or " void " in head)]
    f += [np.log1p(len(re.findall(p, body))) for p in PAT.values()]
    return f


X = np.array([feats(k) for k in fns], dtype=float)
names = ["len", "lines", "body", "params", "void"] + list(PAT)
print(f"{len(fns)} functions, {len(configs)} configs, pass rate per config {Y.mean(0).round(2).min()}-{Y.mean(0).round(2).max()}")
print(f"oracle (any config passes): {Y.max(1).sum()}")


def loo(make):
    """For each held-out function: fit one classifier per config on the other 67, pick the config with the highest
    predicted pass probability (ties to the cheaper one). Returns passes and mean cost per function."""
    got, spent = 0, 0.0
    for i in range(len(fns)):
        tr = np.arange(len(fns)) != i
        mu, sd = X[tr].mean(0), X[tr].std(0) + 1e-9
        p = []
        for j in range(len(configs)):
            y = Y[tr, j]
            if y.min() == y.max():
                p.append(float(y[0]))
                continue
            c = make().fit((X[tr] - mu) / sd, y)
            p.append(c.predict_proba(((X[i] - mu) / sd)[None])[0, 1])
        j = max(range(len(configs)), key=lambda j: (round(p[j], 3), -cost[configs[j]]))
        got += Y[i, j]
        spent += cost[configs[j]]
    return got, spent / len(fns)


def loo_best_single():
    got, spent = 0, 0.0
    for i in range(len(fns)):
        tr = np.arange(len(fns)) != i
        j = max(range(len(configs)), key=lambda j: (Y[tr, j].sum(), -cost[configs[j]]))
        got += Y[i, j]
        spent += cost[configs[j]]
    return got, spent / len(fns)


rows = [("best single config, picked on the other 67", *loo_best_single()),
        ("logistic regression router (C=0.3)", *loo(lambda: LogisticRegression(C=0.3, max_iter=2000))),
        ("random forest router (200 trees, depth 3)", *loo(lambda: RandomForestClassifier(200, max_depth=3, random_state=0)))]
for s in settings:  # run both models in one setting, keep whichever passes (replay decides)
    j0, j1 = configs.index(("base", s)), configs.index(("ft", s))
    rows.append((f"both models, {s} (replay picks)", int((Y[:, j0] | Y[:, j1]).sum()), cost[("base", s)] + cost[("ft", s)]))
for m, s in configs:
    rows.append((f"{m}, {s}", int(Y[:, configs.index((m, s))].sum()), cost[(m, s)]))
print(f"\n{'policy':48} pass/{len(fns)}  GPU s per function")
for name, g, c in sorted(rows, key=lambda r: (-r[1], r[2]))[:16]:
    print(f"{name:48} {g:4}  {c:6.1f}")

# Does anything in the features separate the functions where the models disagree?
dis = [i for i in range(len(fns)) if Y[i].min() != Y[i].max()]
hard = [i for i in range(len(fns)) if Y[i].max() == 0]
print(f"\nfunctions where some configs pass and some fail: {len(dis)}; where none passes: {len(hard)} {[fns[i] for i in hard]}")
rf = RandomForestClassifier(300, max_depth=3, random_state=0).fit(X, Y.mean(1) > 0.75)
print("features most used to tell easy (passes in >75% of configs) from the rest:",
      sorted(zip(rf.feature_importances_.round(3), names), reverse=True)[:6])

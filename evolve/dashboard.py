"""Live view of the evolve runs: reads evolve/runs.json and reloads when it changes.

Run:  uv run --with streamlit --with plotly streamlit run evolve/dashboard.py
Every few seconds it checks evolve/gen*/run.json; when one is newer than runs.json it runs
collect.py (free, no model calls), then redraws from the new runs.json.
"""
import glob, json, os, subprocess, sys, time

import pandas as pd
import plotly.graph_objects as go
import streamlit as st

EV = os.path.dirname(os.path.abspath(__file__))
RUNS = os.path.join(EV, "runs.json")
POLL = 5   # seconds between checks
GEMMA = os.path.join(EV, "whole", ".build", "gemma_results.json")   # from whole/gemma_summary.py, run in WSL

# Generation colours, light theme (the chart's validated palette); gen 7 and later share the last.
GEN_COLOURS = ["#2a78d6", "#eb6834", "#1baf7a", "#eda100", "#e87ba4", "#008300", "#6250d6", "#e34948"]


def newest_gen_file():
    files = glob.glob(os.path.join(EV, "gen*", "run.json"))
    return max((os.path.getmtime(f) for f in files), default=0)


def refresh_if_stale():
    """Re-run collect.py when a generation wrote results after runs.json was made."""
    runs_m = os.path.getmtime(RUNS) if os.path.exists(RUNS) else 0
    if newest_gen_file() > runs_m:
        r = subprocess.run([sys.executable, os.path.join(EV, "collect.py")], capture_output=True, text=True, cwd=os.path.dirname(EV))
        if r.returncode != 0:
            st.session_state["collect_error"] = (r.stderr or r.stdout)[-1500:]
        else:
            st.session_state.pop("collect_error", None)
    return os.path.getmtime(RUNS) if os.path.exists(RUNS) else 0


def cases_pct(results):
    """Recorded cases passed, a unit that does not compile counting all of its own as failed (search.py's measure)."""
    if not results:
        return None
    cases = json.load(open(os.path.join(EV, "split.json"), encoding="utf-8"))["cases"]
    total = sum(cases.get(n) or r.get("total") or 0 for n, r in results.items())
    return 100 * sum(r.get("passed") or 0 for r in results.values()) / total if total else None


@st.cache_data
def load(mtime):
    doc = json.load(open(RUNS, encoding="utf-8"))
    rows = []
    for i in doc["individuals"]:
        g, k = i.get("genome") or {}, i.get("kpis") or {}
        packs = [p["name"].removesuffix(".md") for p in g.get("packs") or []]
        length = k.get("length_vs_rust")
        rows.append(dict(
            gen=i["generation"], id=i["id"], model=str(g.get("model") or i.get("model", {}).get("id", "")),
            agent=g.get("agent"), effort=g.get("effort"), packs=", ".join(packs) or "none",
            short=bool(g.get("short_rules")), unit_set=k.get("pareto_group") or "",
            passed=bool(k.get("quality_pass")), pareto=bool(k.get("pareto")), pareto_cost=bool(k.get("pareto_with_cost")),
            cases_pct=cases_pct(i.get("results")),
            ported_pct=k.get("efficiency_source_ported_pct", k.get("efficiency_rust_ported_pct")),
            shortness=(1 / length) if length else None, length=length,
            tokens=k.get("agent_tokens"), cost=k.get("cost_usd"), cost_basis=k.get("cost_basis", ""),
            usd_per_1k=k.get("usd_per_1k_source_tokens", k.get("usd_per_1k_rust_tokens")),
            repairs=k.get("repair_rounds"),
            source_tokens=k.get("source_tokens"), code_tokens=k.get("code_tokens"),
        ))
    return pd.DataFrame(rows)


def unit_set_label(df, key):
    m = df[df.unit_set == key]
    langs, names = (key.split(": ") + [""])[:2]
    n = len([x for x in names.split(",") if x])
    return f"{langs}, {n} unit{'s' if n != 1 else ''} (gen {', '.join(map(str, sorted(m.gen.unique())))}) · {m.passed.sum()} passing"


AXES = {
    "ported_pct": "source ported per LLM token (%)",
    "shortness": "shortness (source ÷ output)",
    "tokens": "LLM tokens (in + out)",
    "cost": "cost (USD)",
    "usd_per_1k": "USD per 1k source tokens",
    "repairs": "repair rounds",
    "cases_pct": "cases passed (%)",
}
LOG = {"tokens", "cost", "usd_per_1k"}


def scatter(d, x, y, z):
    fig = go.Figure()
    for gen in sorted(d.gen.unique()):
        s = d[d.gen == gen]
        col = GEN_COLOURS[min(gen, len(GEN_COLOURS) - 1)]
        hover = (s.id + " · " + s.model + "<br>packs: " + s.packs + "<br>" +
                 s.passed.map({True: "passed", False: "failed"}) + ", repairs " + s.repairs.astype(str) +
                 "<br>tokens " + s.tokens.map(lambda v: f"{v:,.0f}" if pd.notna(v) else "–") +
                 ", cost " + s.cost.map(lambda v: f"${v:.4f}" if pd.notna(v) else "–"))
        ring = s.pareto_cost if "cost" in (x, y, z) or "usd_per_1k" in (x, y, z) else s.pareto
        marker = dict(color=col, size=11 if z is None else 6, symbol=["circle" if p else "x" for p in s.passed],
                      line=dict(color="#111", width=[3 if r else 0 for r in ring]))
        kw = dict(name=f"gen {gen}", mode="markers+text", text=s.id, textposition="top center",
                  hovertext=hover, hoverinfo="text", marker=marker)
        if z is None:
            fig.add_trace(go.Scatter(x=s[x], y=s[y], **kw))
        else:
            fig.add_trace(go.Scatter3d(x=s[x], y=s[y], z=s[z], **kw))
    if z is None:
        fig.update_xaxes(title=AXES[x], type="log" if x in LOG else "linear")
        fig.update_yaxes(title=AXES[y], type="log" if y in LOG else "linear")
        fig.update_layout(height=560)
    else:
        fig.update_layout(height=680, scene=dict(
            xaxis=dict(title=AXES[x], type="log" if x in LOG else "linear"),
            yaxis=dict(title=AXES[y], type="log" if y in LOG else "linear"),
            zaxis=dict(title=AXES[z], type="log" if z in LOG else "linear")))
    fig.update_layout(margin=dict(l=10, r=10, t=10, b=10), legend_title_text="generation",
                      uirevision="keep")   # keep zoom and camera across reloads
    return fig


# Kinds of compiling body, bottom up, with the colours of GEN_COLOURS.
GEMMA_KINDS = [("real", "real code", "#2a78d6"), ("pass_right", "`pass`, C++ is empty", "#1baf7a"),
               ("pass_wrong", "`pass`, C++ is not empty (wrong)", "#eb6834")]


def gemma_bars(g):
    """One bar per run: how many of the functions sent compile, split by what the bodies hold."""
    names = [f"{r.label} · {r.gate} gate" for r in g.itertuples()]
    fig = go.Figure()
    for key, title, colour in GEMMA_KINDS:
        fig.add_trace(go.Bar(y=names, x=g[key], name=title.replace("`", ""), orientation="h", text=[v or "" for v in g[key]],
                             textposition="inside", insidetextanchor="middle", textangle=0,
                             marker=dict(color=colour, line=dict(color="#fff", width=2)),
                             customdata=g[["compiled", "sent"]].values,
                             hovertemplate="%{y}<br>" + title.replace("`", "") + ": %{x}<br>%{customdata[0]} of %{customdata[1]} compile<extra></extra>"))
    fig.update_xaxes(title=f"functions that compile (of {g.sent.max()} sent)")
    fig.update_yaxes(autorange="reversed")
    fig.update_layout(barmode="stack", height=110 + 46 * len(g), margin=dict(l=10, r=10, t=40, b=10), uirevision="keep",
                      legend=dict(orientation="h", y=1.02, yanchor="bottom", traceorder="normal"))
    return fig


def gemma_page():
    if not os.path.exists(GEMMA):
        st.info("No results yet: run evolve/whole/gemma_summary.py in WSL.")
        return
    g = pd.DataFrame(json.load(open(GEMMA, encoding="utf-8")))
    st.caption(f"Local gemma-4-12b on {g.sent.max()} EnergyPlus functions, temperature 0 · updated "
               f"{time.strftime('%H:%M:%S', time.localtime(os.path.getmtime(GEMMA)))}. Compiling is not correct, and replay results are not shown here; "
               "these are other units than the evolve runs, so the two are not on one scale.")
    st.plotly_chart(gemma_bars(g), width="stretch")
    st.caption("The new gate adds repair rules, a template for `new (this) X()` and a check that refuses wrong `pass`; "
               "the old gate only compiles the replies. Seconds are generation alone, for all functions sent.")
    st.dataframe(g, hide_index=True, width="stretch", column_order=["label", "gate", "compiled", "real", "template", "autofix",
                                                                    "pass_right", "pass_wrong", "sent", "seconds", "run"])


st.set_page_config(page_title="Evolve runs", layout="wide")


@st.fragment(run_every=POLL)
def watcher():
    m = refresh_if_stale()
    if st.session_state.get("seen") is None:
        st.session_state["seen"] = m
    elif m != st.session_state["seen"]:
        st.session_state["seen"] = m
        st.rerun(scope="app")
    st.caption(f"runs.json updated {time.strftime('%H:%M:%S', time.localtime(m))} · checked {time.strftime('%H:%M:%S')}, every {POLL} s")
    if st.session_state.get("collect_error"):
        st.error("collect.py failed:\n\n" + st.session_state["collect_error"])


st.title("Evolve: LLM setups porting code to Mojo")
watcher()
with st.sidebar:
    data = st.radio("Show", ["Evolve runs", "Local Gemma"], horizontal=True)
if data == "Local Gemma":
    gemma_page()
    st.stop()
df = load(os.path.getmtime(RUNS))

with st.sidebar:
    sets = sorted(df.unit_set.unique(), key=lambda k: (-df[df.unit_set == k].gen.max(), k))
    choice = st.selectbox("Units ported", ["All runs"] + sets,
                          format_func=lambda k: k if k == "All runs" else unit_set_label(df, k),
                          help="Efficiency depends on which units a run ported; Pareto rings compare runs of one set.")
    gens = st.multiselect("Generations", sorted(df.gen.unique()), default=sorted(df.gen.unique()))
    only_pass = st.checkbox("Passing runs only", value=True, help="A failed run's efficiency and length are not comparable. Local runs stay, marked ✕ when failed.")
    st.divider()
    view = st.radio("View", ["2D", "3D"], horizontal=True)
    keys = list(AXES)
    x = st.selectbox("X", keys, index=0, format_func=AXES.get)
    y = st.selectbox("Y", keys, index=1, format_func=AXES.get)
    z = st.selectbox("Z", keys, index=4, format_func=AXES.get) if view == "3D" else None

d = df[df.gen.isin(gens)]
if choice != "All runs":
    d = d[d.unit_set == choice]
if only_pass:
    d = d[d.passed | (d.agent == "local")]

billed = d[d.cost_basis.str.startswith("billed")]
c = st.columns(5)
c[0].metric("Runs", len(d))
c[1].metric("Passing", int(d.passed.sum()))
c[2].metric("Billed cost", f"${billed.cost.sum():.4f}", help="OpenRouter usage.cost; harness-run estimates are left out")
# Efficiency and cost per source token depend on which units a run ported (a one-unit run with a
# short prompt scores 29%), so the "best" figures come from one unit set: the chosen one, or with
# "All runs" the set with the most runs.
ref = d if choice != "All runs" else d[d.unit_set == d.unit_set.value_counts().idxmax()] if len(d) else d
best = ref[ref.passed].sort_values("ported_pct", ascending=False).head(1)
c[3].metric("Best ported per token", f"{best.ported_pct.iloc[0]:.1f}%" if len(best) else "–",
            best.id.iloc[0] + f" (gen {best.gen.iloc[0]})" if len(best) else None, delta_color="off")
cheap = ref[ref.passed & ref.usd_per_1k.notna()].sort_values("usd_per_1k").head(1)
if choice == "All runs" and len(ref):
    st.caption(f"Best figures are from the unit set with the most runs: {unit_set_label(df, ref.unit_set.iloc[0])}. "
               "Efficiency is only comparable within one unit set.")
c[4].metric("Cheapest per 1k source tokens", f"${cheap.usd_per_1k.iloc[0]:.4f}" if len(cheap) else "–",
            cheap.id.iloc[0] + f" (gen {cheap.gen.iloc[0]})" if len(cheap) else None, delta_color="off")

plot = d.dropna(subset=[a for a in (x, y, z) if a])
if len(plot):
    st.plotly_chart(scatter(plot, x, y, z), width="stretch")
    st.caption("● passed · ✕ failed · dark ring = on the Pareto front of its unit set "
               "(with cost when an axis is a cost). Runs missing a value on an axis are left out of the plot.")
else:
    st.info("No runs with values on these axes.")

st.dataframe(
    d.sort_values(["passed", "gen", "ported_pct"], ascending=[False, False, False]),
    hide_index=True, width="stretch",
    column_config={
        "ported_pct": st.column_config.NumberColumn("ported %/token", format="%.2f"),
        "shortness": st.column_config.NumberColumn(format="%.2f"),
        "length": st.column_config.NumberColumn("length ×", format="%.2f"),
        "cost": st.column_config.NumberColumn(format="$%.4f"),
        "usd_per_1k": st.column_config.NumberColumn("$ / 1k source", format="$%.4f"),
        "tokens": st.column_config.NumberColumn(format="%d"),
    })

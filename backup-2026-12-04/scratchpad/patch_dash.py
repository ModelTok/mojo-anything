import os
p = os.path.expanduser("~/github/mojo-anything/evolve/dashboard.py")
f = open(p).read()


def sub(o, n):
    global f
    assert f.count(o) == 1, (f.count(o), o)
    f = f.replace(o, n)


sub('POLL = 5   # seconds between checks\n',
    'POLL = 5   # seconds between checks\nGEMMA = os.path.join(EV, "whole", ".build", "gemma_results.json")   # from whole/gemma_summary.py, run in WSL\n')
sub('st.set_page_config(', '''# Kinds of compiling body, bottom up, with the colours of GEN_COLOURS.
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
               f"{time.strftime('%H:%M:%S', time.localtime(os.path.getmtime(GEMMA)))}. Compiling is not correct: none of these is replayed, "
               "and they are other units than the evolve runs, so the two are not on one scale.")
    st.plotly_chart(gemma_bars(g), width="stretch")
    st.caption("The new gate adds repair rules, a template for `new (this) X()` and a check that refuses wrong `pass`; "
               "the old gate only compiles the replies. Seconds are generation alone, for all functions sent.")
    st.dataframe(g, hide_index=True, width="stretch", column_order=["label", "gate", "compiled", "real", "template", "autofix",
                                                                    "pass_right", "pass_wrong", "sent", "seconds", "run"])


st.set_page_config(''')
sub('df = load(os.path.getmtime(RUNS))\n', '''with st.sidebar:
    data = st.radio("Show", ["Evolve runs", "Local Gemma"], horizontal=True)
if data == "Local Gemma":
    gemma_page()
    st.stop()
df = load(os.path.getmtime(RUNS))
''')
open(p, "w").write(f)

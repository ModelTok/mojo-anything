"""Generate the instrumented EnergyPlus source tree for the recorder (see NOTES.md).

Usage: python3 evolve/whole/recorder/gen.py [--only REGEX] [--shards N]

Reads the type model, the skeleton index, recorder bodies (bodies.py) and the chunk index, and
writes into ~/github/ep-rec/tree (a hard-linked copy of the pristine export in ~/github/ep-rec/orig;
files are replaced, never written through the links):
  - every instrumented function body wrapped with a rec::Guard (no newline is added: line numbers
    stay as in the original);
  - src/EnergyPlus/rec/: the runtime (rt/*) and the generated encoder units rec_g*.cc, rec_table.cc;
  - CMake changes: the generated units in energypluslib, rec_guard.hh force-included in C++ units,
    -Werror dropped (warnings do not change code generation).
--only REGEX instruments only skeleton functions whose qualified name matches (pipeline tests).
overrides.json (next to this file) holds what compile errors taught: see its keys below.
"""
import json, os, re, shutil, sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
WHOLE = os.path.dirname(HERE)
BUILD = os.path.join(WHOLE, ".build")
HOME = os.path.expanduser("~")
ORIG = os.path.join(HOME, "github/ep-rec/orig")
TREE = os.path.join(HOME, "github/ep-rec/tree")
REC = os.path.join(TREE, "src/EnergyPlus/rec")

# State fields left out of every closure: pure memo caches, whose entries are computed from the
# cache key alone (the input rounded to the grid point), so a hit returns the same bits as
# recomputing. Caches that store the result for the first exact input of a bin
# (PsychrometricCacheData::cached_Tsat, cached_Tsat_HPb, FluidData::cached_t_sh) change results
# on a hit and stay in.
EXCLUDE_KEYS = {
    "EnergyPlus::PsychrometricCacheData::cached_Twb",
    "EnergyPlus::PsychrometricCacheData::cached_Psat",
}

NOT_NAMEABLE = ("(anonymous", "(unnamed", "(lambda", "type-parameter", "(unknown")


def write_if_changed(path, text):
    data = text.encode() if isinstance(text, str) else text
    if os.path.exists(path):
        with open(path, "rb") as f:
            if f.read() == data:
                return False
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".rec-tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)  # replaces the hard link, never writes through it
    return True


def cstr(s):
    return json.dumps(s)


def load():
    tm = json.load(open(os.path.join(BUILD, "typemodel.json")))
    sk = json.load(open(os.path.join(BUILD, "skeleton_index.json")))["functions"]
    bodies = json.load(open(os.path.join(BUILD, "rec", "bodies.json")))
    chunks = json.load(open(os.path.join(WHOLE, "..", "chunks", "energyplus.json")))["chunks"]
    ov_path = os.path.join(HERE, "overrides.json")
    ov = json.load(open(ov_path)) if os.path.exists(ov_path) else {}
    return tm, sk, bodies, chunks, ov


def state_structs(tm):
    """short struct name -> (EnergyPlusData member, struct full name, is unique_ptr)"""
    ep = tm["records"]["c:@N@EnergyPlus@S@EnergyPlusData"]
    out = {}
    for f in ep["fields"]:
        m = re.match(r"std::unique_ptr<(.*)>$", f["canonical"])
        full = m.group(1) if m else f["canonical"]
        if not full.startswith("EnergyPlus::"):
            continue
        out[full.split("::")[-1]] = (f["name"], full, bool(m))
    return out


def closure(chunks, structs, recs_by_name):
    """function name -> sorted list of (key, member, field, uptr) its calls may touch"""
    fns = {c["name"]: c for c in chunks if c["kind"] == "function"}
    own = {}
    keys = {}
    for name, c in fns.items():
        s = set()
        for sf in c.get("state_fields", []):
            st, _, field = sf.rpartition("::")
            if st not in structs:
                continue
            member, full, uptr = structs[st]
            rec = recs_by_name.get(full)
            if rec is None or field not in {f["name"] for f in rec["fields"]}:
                continue
            key = f"{full}::{field}"
            if key in EXCLUDE_KEYS:
                continue
            keys[key] = (member, field, uptr)
            s.add(key)
        own[name] = s
    # Tarjan SCC over the call graph, then union in reverse topological order.
    sys.setrecursionlimit(100000)
    index, low, onstack, stack, comp = {}, {}, set(), [], {}
    order = []
    counter = [0]

    def strong(v):
        work = [(v, iter(fns[v].get("calls", [])))]
        index[v] = low[v] = counter[0]
        counter[0] += 1
        stack.append(v)
        onstack.add(v)
        while work:
            node, it = work[-1]
            advanced = False
            for w in it:
                if w not in fns:
                    continue
                if w not in index:
                    index[w] = low[w] = counter[0]
                    counter[0] += 1
                    stack.append(w)
                    onstack.add(w)
                    work.append((w, iter(fns[w].get("calls", []))))
                    advanced = True
                    break
                elif w in onstack:
                    low[node] = min(low[node], index[w])
            if advanced:
                continue
            work.pop()
            if work:
                low[work[-1][0]] = min(low[work[-1][0]], low[node])
            if low[node] == index[node]:
                members = []
                while True:
                    x = stack.pop()
                    onstack.discard(x)
                    members.append(x)
                    if x == node:
                        break
                order.append(members)

    for v in fns:
        if v not in index:
            strong(v)
    allkeys = sorted(keys)
    bit = {k: i for i, k in enumerate(allkeys)}
    cl = {}
    for members in order:  # callees' components come first
        m = 0
        for x in members:
            for k in own[x]:
                m |= 1 << bit[k]
        mem = set(members)
        for x in members:
            for w in fns[x].get("calls", []):
                if w in fns and w not in mem:
                    m |= cl[w]
        for x in members:
            cl[x] = m
    return cl, allkeys, keys


def main():
    only = re.compile(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    nshards = int(sys.argv[sys.argv.index("--shards") + 1]) if "--shards" in sys.argv else 16
    tm, sk, bodies, chunks, ov = load()
    R = tm["records"]
    recs_by_name = {}
    for usr, r in R.items():
        recs_by_name.setdefault(r["name"], r)
    templ_names = {r["name"] for r in R.values() if r["kind"] == "CLASS_TEMPLATE"}
    cc_records = {r["name"] for r in R.values() if r["file"].endswith((".cc", ".cpp"))}
    skip_records = set(ov.get("skip_records", []))
    opaque_fields = set(ov.get("opaque_fields", []))
    noret = set(ov.get("noret", []))
    skip_fns = set(ov.get("skip", []))
    opaque_params = {k: set(v) for k, v in ov.get("opaque_params", {}).items()}
    opaque_this = set(ov.get("opaque_this", []))
    use_spelling = set(ov.get("ret_spelling", []))

    def nameable(t):
        if any(x in t for x in NOT_NAMEABLE):
            return False
        for q in re.findall(r"[A-Za-z_][A-Za-z_0-9]*(?:::[A-Za-z_][A-Za-z_0-9]*)+", t):
            if q in cc_records:
                return False
        return True

    # ---- records to encode
    def gen_ok(r):
        if r["kind"] not in ("STRUCT_DECL", "CLASS_DECL"):
            return False
        if not r["file"].startswith("src/EnergyPlus/") or not r["file"].endswith((".hh", ".h", ".hpp")):
            return False
        if not nameable(r["name"]) or r["name"] in skip_records or r["name"] in templ_names:
            return False
        if r["name"].startswith(("std::", "fmt::", "nlohmann::")):
            return False
        parts = r["name"].split("::")
        for i in range(1, len(parts)):
            if "::".join(parts[:i]) in templ_names:
                return False
        return True

    gen_recs = {usr: r for usr, r in R.items() if gen_ok(r)}

    def fields_of(usr, seen=()):
        """[(cast-to-base or None, field)] base-class fields first."""
        r = R[usr]
        out = []
        for b in r["bases"]:
            if b["usr"] in gen_recs and b["usr"] not in seen:
                for cast, f in fields_of(b["usr"], seen + (usr,)):
                    out.append((cast or R[b["usr"]]["name"], f))
        for f in r["fields"]:
            if f["name"]:
                out.append((None, f))
        return out

    # ---- functions to instrument
    structs = state_structs(tm)
    cl, allkeys, keyinfo = closure(chunks, structs, recs_by_name)
    key_index = {k: i for i, k in enumerate(allkeys)}
    used_keys = set()
    fns = {}
    for fid, s in sk.items():
        b = bodies.get(fid)
        if b is None or fid in skip_fns:
            continue
        if b["constexpr"] or b["variadic"] or b["try"] or b["template"]:
            continue
        if only and not only.search(s["cpp"]):
            continue
        fns[fid] = b
    # functions whose body names __func__ & co. keep the plain wrap (no lambda): their name would change
    files_text = {}

    def text(rel):
        if rel not in files_text:
            with open(os.path.join(ORIG, rel), "rb") as f:
                files_text[rel] = f.read()
        return files_text[rel]

    for fid, b in fns.items():
        body = text(b["file"])[b["open"]:b["close"] + 1]
        if re.search(rb"__func__|__FUNCTION__|__PRETTY_FUNCTION__", body):
            noret.add(fid)

    # ---- per-function encoders and rewrite plans
    fn_info = {}
    edits = defaultdict(list)  # file -> [(offset, text)]
    for fid in sorted(fns, key=lambda x: int(x[1:])):
        b = fns[fid]
        n = int(fid[1:])
        params = b["params"]
        state_arg = next((i for i, p in enumerate(params) if re.fullmatch(r"(const )?EnergyPlus::EnergyPlusData &", p["canonical"])), -1)
        self_kind = 0
        if b["method"] and not b["static"]:
            self_kind = 2 if b["kind"] == "CONSTRUCTOR" else 1
        res = b["result"]["canonical"]
        if b["kind"] in ("CONSTRUCTOR", "DESTRUCTOR") or res == "void":
            ret = 0
        elif fid in noret:
            ret = 2
        else:
            ret = 1
        rtype = res if (nameable(res) and fid not in use_spelling) else b["result"]["spelling"]
        if ret == 1 and not nameable(rtype):
            ret = 2
        # encoder body
        lines = [f"void {fid}(int what, W &w, const void *self, const void *const *a, const void *value)", "{",
                 "    (void)self; (void)a; (void)value;", "    switch (what) {"]
        owner = b.get("owner_name")
        if self_kind:
            if owner and nameable(owner) and owner not in cc_records and fid not in opaque_this and not any(owner.startswith(t + "::") or owner == t for t in templ_names):
                lines.append(f"    case 0: enc_obj(w, *static_cast<cp<{owner}>>(self)); return;")
            else:
                lines.append(f"    case 0: w.opaque({cstr(owner or '?')}); return;")
        lines.append("    case 1:")
        lines.append("        w.c('[');")
        for i, p in enumerate(params):
            if i:
                lines.append("        w.c(',');")
            t = p["canonical"]
            if i == state_arg:
                lines.append("        w.null();")
            elif not p["name"]:
                lines.append('        w.opaque("unnamed parameter");')
            elif not nameable(t) or i in opaque_params.get(fid, ()):
                lines.append(f"        w.opaque({cstr(t)});")
            else:
                lines.append(f"        enc_obj(w, *static_cast<cp<std::remove_reference_t<{t}>>>(a[{i}]));")
        lines.append("        w.c(']');")
        lines.append("        return;")
        if ret == 1:
            lines.append(f"    case 2: enc_obj(w, *static_cast<cp<std::remove_reference_t<{res if nameable(res) else rtype}>>>(value)); return;")
        lines += ["    }", "}"]
        keys = []
        name = sk[fid]["cpp"]
        if name in cl:
            m = cl[name]
            i = 0
            while m:
                if m & 1:
                    keys.append(allkeys[i])
                m >>= 1
                i += 1
        used_keys.update(keys)
        fn_info[fid] = {"n": n, "code": "\n".join(lines), "nargs": len(params), "state_arg": state_arg,
                        "self": self_kind, "ret": ret, "keys": sorted(keys)}
        # source edit
        selfx = "this" if self_kind else "nullptr"
        args = ", ".join(f"::rec::ad({p['name']})" if p["name"] else "nullptr" for p in params)
        head = f"{{ ::rec::Guard __rg({n}u); if (__rg.hit) __rg.begin({selfx}, {{{args}}}); "
        if ret == 1:
            pre = head + f"try {{ return __rg.ret([&]() -> {rtype} "
            post = " ()); } catch (...) { __rg.raise(); throw; } }"
        else:
            pre = head + "try "
            post = " catch (...) { __rg.raise(); throw; } }"
        edits[b["file"]].append((b["open"], pre))
        edits[b["file"]].append((b["close"] + 1, post))

    # ---- rewrite sources: start from the pristine text every time
    changed = 0
    instrumented_files = set(edits)
    prev_list = os.path.join(BUILD, "rec", "rewritten.json")
    prev = set(json.load(open(prev_list))) if os.path.exists(prev_list) else set()
    for rel in sorted(instrumented_files | prev):
        data = text(rel) if rel in instrumented_files else open(os.path.join(ORIG, rel), "rb").read()
        for off, ins in sorted(edits.get(rel, []), key=lambda x: -x[0]):
            data = data[:off] + ins.encode() + data[off:]
        changed += write_if_changed(os.path.join(TREE, rel), data)
    json.dump(sorted(instrumented_files), open(prev_list, "w"))

    # ---- generated units
    headers = set()
    for r in gen_recs.values():
        headers.add(r["file"])
    for fid in fns:
        f = tm["functions"].get(sk[fid]["usr"])
        if f and f["file"].endswith((".hh", ".h", ".hpp")) and f["file"].startswith("src/EnergyPlus/"):
            headers.add(f["file"])
    bad_headers = set(ov.get("skip_headers", []))
    inc = ["#include <EnergyPlus/Data/EnergyPlusData.hh>"]
    for h in sorted(headers - bad_headers):
        rel = h[len("src/"):]
        if "/AirflowNetwork/include/" in rel:
            rel = rel.split("/include/", 1)[1]
        inc.append(f"#include <{rel}>")
    # unnamed structs (`struct { ... } Sol;`) cannot be named: their fields are written inline
    loc = re.compile(r"\((?:unnamed|anonymous) struct at [^)]*\)$")
    unnamed = {}
    for r in R.values():
        m = loc.search(r["name"])
        if m:
            unnamed[m.group(0)] = r

    def emit(acc, canonical, indent="    ", depth=0):
        m = loc.search(canonical.strip())
        r = unnamed.get(m.group(0)) if m else None
        if r is None or depth > 8:
            return [f"{indent}enc(w, {acc});"]
        out = [f"{indent}w.c('{{');"]
        for i, sf in enumerate(x for x in r["fields"] if x["name"]):
            out.append(f"{indent}w.raw({cstr((',' if i else '') + json.dumps(sf['name']) + ':')});")
            out += emit(f"{acc}.{sf['name']}", sf["canonical"], indent, depth + 1)
        out.append(f"{indent}w.c('}}');")
        return out

    decls = []
    rec_code = []
    for usr, r in sorted(gen_recs.items(), key=lambda x: x[1]["name"]):
        nm = r["name"]
        decls.append(f"void enc_rec(W &w, const {nm} &v);")
        body = [f"void enc_rec(W &w, const {nm} &v)", "{", "    (void)v;", "    w.c('{');"]
        first = True
        for cast, f in fields_of(usr):
            key = f"{nm}::{f['name']}" if cast is None else f"{cast}::{f['name']}"
            acc = f"v.{f['name']}" if cast is None else f"((const {cast} &)v).{f['name']}"  # C cast: private bases too
            body.append(f"    w.raw({cstr(('' if first else ',') + json.dumps(f['name']) + ':')});")
            if key in opaque_fields or f"{nm}::{f['name']}" in opaque_fields:
                body.append(f"    w.opaque({cstr(f['canonical'])});")
            else:
                body += emit(acc, f["canonical"])
            first = False
        body += ["    w.c('}');", "}"]
        rec_code.append("\n".join(body))
    # pointers into state containers: P -> [(member, key, field)]
    holders = defaultdict(list)
    cont = re.compile(r"^(?:std::vector|EnergyPlus::EPVector|ObjexxFCL::Array1D)<(.+)>$")
    for short, (member, full, uptr) in sorted(structs.items()):
        r = recs_by_name.get(full)
        if r is None or not uptr:
            continue
        for f in r["fields"]:
            m = cont.match(f["canonical"])
            if not m:
                continue
            inner = m.group(1).strip()
            mm = re.fullmatch(r"(?:std::unique_ptr|std::shared_ptr)<(.+)>", inner)
            p = mm.group(1) if mm else (inner[:-1].strip() if inner.endswith("*") else inner)
            p = re.sub(r"^const ", "", p)
            if p in {x["name"] for x in gen_recs.values()}:
                owning = not inner.endswith("*")
                same_ns = (full.rsplit("::", 1)[0] == p.rsplit("::", 1)[0]
                           or f["name"].lower().startswith(p.rsplit("::", 1)[-1].lower()))
                holders[p].append((not owning, not same_ns, f"{full}::{f['name']}", member, f["name"]))
    ptr_code = []
    for p, hs in sorted(holders.items()):
        # the container that owns the objects, or the one of the type's own module, is named first
        hs = [(member, key, field) for _, _, key, member, field in sorted(hs)]
        decls.append(f"bool enc_ptr(W &w, const {p} *p);")
        body = [f"bool enc_ptr(W &w, const {p} *p)", "{", "    if (!g_state) return false;",
                "    auto const &st = *static_cast<const EnergyPlus::EnergyPlusData *>(g_state);", "    long i;"]
        for member, key, field in hs:
            body.append(f"    if (st.{member} && (i = find_pos(st.{member}->{field}, p)) >= 0) {{ ptr_path(w, {cstr(key)}, i); return true; }}")
        body += ["    return false;", "}"]
        ptr_code.append("\n".join(body))
    decls.append("inline bool enc_ptr(W &, const W *) { return false; } // keeps the name declared")
    # the first container of a pointee type that holds raw pointers owns the objects: write them
    owned_keys = set()
    for p, hs in holders.items():
        first = sorted(hs)[0]
        if first[0]:  # pointer elements
            owned_keys.add(first[2])
    # polymorphic records: derived records, most derived first (no virtual inheritance on the way)
    parents = {usr: [b for b in r["bases"] if b["usr"] in gen_recs] for usr, r in gen_recs.items()}
    desc = defaultdict(list)
    for usr in gen_recs:
        stack = [(usr, 0)]
        while stack:
            u, depth = stack.pop()
            for b in parents.get(u, []):
                if b.get("virtual"):
                    continue
                desc[b["usr"]].append((depth + 1, gen_recs[usr]["name"]))
                stack.append((b["usr"], depth + 1))
    dyn_code = []
    for busr, ds in sorted(desc.items(), key=lambda x: gen_recs[x[0]]["name"]):
        bname = gen_recs[busr]["name"]
        decls.append(f"void enc_dyn(W &w, const {bname} &v);")
        body = [f"void enc_dyn(W &w, const {bname} &v)", "{"]
        for depth, dname in sorted(set(ds), key=lambda x: (-x[0], x[1])):
            body.append(f"    if (enc_as<{dname}>(w, v, {cstr(dname)})) return;")
        body += ["    enc(w, v);", "}"]
        dyn_code.append("\n".join(body))
    decls.append("inline void enc_dyn(W &, const W &) {} // keeps the name declared")
    decls.insert(0, "extern const void *g_state;")
    sf_code = []
    sf_keys = sorted(used_keys)
    for i, k in enumerate(sf_keys):
        member, field, uptr = keyinfo[k]
        acc = f"st.{member}->{field}" if uptr else f"st.{member}.{field}"
        guard = f"    if (!st.{member}) {{ w.null(); return; }}\n" if uptr else ""
        call = "enc_owned" if k in owned_keys else "enc"
        sf_code.append(f"void sf{i}(W &w, const void *s)\n{{\n    auto const &st = *static_cast<const EnergyPlus::EnergyPlusData *>(s);\n{guard}    {call}(w, {acc});\n}}")
    sf_idx = {k: i for i, k in enumerate(sf_keys)}

    if os.path.isdir(REC):
        for f in os.listdir(REC):
            if f.startswith("rec_g") and f.endswith(".cc") and int(re.sub(r"\D", "", f) or 0) >= nshards:
                os.remove(os.path.join(REC, f))
    for f in ("rec_w.hh", "rec_guard.hh", "rec_tab.hh", "rec_enc.hh", "rec_rt.cc"):
        write_if_changed(os.path.join(REC, f), open(os.path.join(HERE, "rt", f), "rb").read())
    allh = ["// generated by evolve/whole/recorder/gen.py", "#pragma once", *inc, '#include "rec_w.hh"',
            "namespace rec {", *decls, "}", '#include "rec_enc.hh"', '#include "rec_tab.hh"']
    write_if_changed(os.path.join(REC, "rec_all.hh"), "\n".join(allh) + "\n")
    items = [("r", c) for c in rec_code] + [("p", c) for c in ptr_code] + [("d", c) for c in dyn_code] +[("s", c) for c in sf_code] + [("f", fn_info[f]["code"]) for f in sorted(fn_info, key=lambda x: int(x[1:]))]
    shards = [[] for _ in range(nshards)]
    sizes = [0] * nshards
    for kind, c in items:
        i = sizes.index(min(sizes))
        shards[i].append(c)
        sizes[i] += len(c)
    for i, s in enumerate(shards):
        src = ["// generated by evolve/whole/recorder/gen.py", '#include "rec_all.hh"',
               "#pragma GCC diagnostic ignored \"-Wunused-parameter\"", "namespace rec {", *s, "}"]
        write_if_changed(os.path.join(REC, f"rec_g{i:02d}.cc"), "\n".join(src) + "\n")
    maxn = max(int(f[1:]) for f in sk) + 1
    tab = ["// generated by evolve/whole/recorder/gen.py", "#include <cstdint>", '#include "rec_tab.hh"', "namespace rec {"]
    for fid in sorted(fn_info, key=lambda x: int(x[1:])):
        tab.append(f"void {fid}(int, W &, const void *, const void *const *, const void *);")
    for i in range(len(sf_keys)):
        tab.append(f"void sf{i}(W &, const void *);")
    tab.append(f"uint32_t g_cnt[{maxn}];")
    tab.append(f"uint8_t g_taken[{maxn}];")
    for fid, fi in fn_info.items():
        idxs = ", ".join(str(sf_idx[k]) for k in fi["keys"])
        tab.append(f"static const uint32_t sf_{fid}[] = {{{idxs or '0'}}};")
    tab.append(f"const FnInfo g_fn[{maxn}] = {{")
    for n in range(maxn):
        fid = f"F{n}"
        fi = fn_info.get(fid)
        if fi is None:
            tab.append(f'    {{"{fid}", nullptr, 0, -1, 0, 0, nullptr, 0}},')
        else:
            tab.append(f'    {{"{fid}", {fid}, {fi["nargs"]}, {fi["state_arg"]}, {fi["self"]}, {fi["ret"]}, sf_{fid}, {len(fi["keys"])}}},')
    tab.append("};")
    tab.append(f"const uint32_t g_nfn = {maxn};")
    tab.append(f"const SfInfo g_sf[{max(1, len(sf_keys))}] = {{")
    for i, k in enumerate(sf_keys):
        tab.append(f"    {{{cstr(k)}, sf{i}}},")
    if not sf_keys:
        tab.append("    {\"\", nullptr},")
    tab.append("};")
    tab.append(f"const uint32_t g_nsf = {len(sf_keys)};")
    tab.append("}")
    write_if_changed(os.path.join(REC, "rec_table.cc"), "\n".join(tab) + "\n")

    # ---- CMake: generated units, forced include, no -Werror
    cm = os.path.join("src/EnergyPlus/CMakeLists.txt")
    t = open(os.path.join(ORIG, cm)).read()
    units = ["rec/rec_rt.cc", "rec/rec_table.cc"] + [f"rec/rec_g{i:02d}.cc" for i in range(nshards)]
    add = ("\n# recorder (evolve/whole/recorder)\n"
           f"set(REC_GEN {' '.join(units[2:])})\n"
           f"target_sources(energypluslib PRIVATE {' '.join(units)})\n"
           "set_source_files_properties(${REC_GEN} PROPERTIES COMPILE_OPTIONS \"-fno-access-control;-O1;-Wno-unused-parameter\" SKIP_PRECOMPILE_HEADERS ON)\n"
           "set_source_files_properties(rec/rec_rt.cc rec/rec_table.cc PROPERTIES SKIP_PRECOMPILE_HEADERS ON)\n")
    anchor = "add_library(energypluslib STATIC ${SRC})\n"
    assert anchor in t
    t = t.replace(anchor, anchor + add)
    write_if_changed(os.path.join(TREE, cm), t)
    cf = "cmake/CompilerFlags.cmake"
    t = open(os.path.join(ORIG, cf)).read()
    t2 = t.replace("target_compile_options(project_warnings INTERFACE -Werror)", "# -Werror dropped by the recorder")
    assert t2 != t
    write_if_changed(os.path.join(TREE, cf), t2)
    # The export has no .git: give Version.cmake the hash, forced on every configure (otherwise the
    # cached value keeps gaining " (No OpenGL)" each time CMake re-runs, and the version line in
    # every output changes).
    vc = "cmake/Version.cmake"
    t = open(os.path.join(ORIG, vc)).read()
    sha = os.popen(f"git -C {os.path.join(HOME, 'github/EnergyPlus')} rev-parse --short=10 HEAD").read().strip()
    old = 'set(CMAKE_VERSION_BUILD "Unknown" CACHE STRING "Build number")'
    assert old in t and sha
    write_if_changed(os.path.join(TREE, vc), t.replace(old, f'set(CMAKE_VERSION_BUILD "{sha}" CACHE STRING "Build number" FORCE)'))
    top = "CMakeLists.txt"
    t = open(os.path.join(ORIG, top)).read()
    guard = os.path.join(REC, "rec_guard.hh")
    # -ftrivial-auto-var-init=zero: locals EnergyPlus declares without a value (output arguments)
    # are recorded as 0 instead of whatever the stack held (which differed between runs).
    line = (f'add_compile_options("$<$<COMPILE_LANGUAGE:CXX>:SHELL:-include {guard}>")\n'
            'add_compile_options("$<$<COMPILE_LANGUAGE:CXX>:-ftrivial-auto-var-init=zero>")\n')
    anchor = "project(EnergyPlus"
    i = t.index(anchor)
    j = t.index("\n", i) + 1
    t = t[:j] + line + t[j:]
    write_if_changed(os.path.join(TREE, top), t)
    stats = {"instrumented": len(fn_info), "ret_captured": sum(1 for f in fn_info.values() if f["ret"] == 1),
             "ret_not_captured": sum(1 for f in fn_info.values() if f["ret"] == 2),
             "records": len(gen_recs), "state_fields": len(sf_keys), "files_rewritten": len(instrumented_files),
             "files_changed_now": changed}
    json.dump(stats, open(os.path.join(BUILD, "rec", "gen_stats.json"), "w"), indent=1)
    json.dump({fid: {"cpp": sk[fid]["cpp"], "ret": fi["ret"], "state_keys": len(fi["keys"]),
                     "opaque_params": sorted(opaque_params.get(fid, ()))}
               for fid, fi in fn_info.items()},
              open(os.path.join(BUILD, "rec", "instrumented.json"), "w"), indent=0, sort_keys=True)
    print(json.dumps(stats))


if __name__ == "__main__":
    main()

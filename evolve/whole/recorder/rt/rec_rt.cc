// Runtime of the EnergyPlus recorder: frames, sampling state and the output file.
// Records go to $REC_OUT (one JSON object per line, in the order calls finish), tagged with
// $REC_RUN; split.py sorts them into cases/<F-id>.jsonl.
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cxxabi.h>
#include <exception>
#include <initializer_list>
#include <memory>
#include <stdexcept>
#include <string>
#include <typeinfo>

#include "rec_guard.hh"
#include "rec_tab.hh"

namespace rec {

uint64_t g_seq = 0;
int g_busy = 0;
int g_enabled = 0;
const void *g_state = nullptr; // the EnergyPlusData of the run, from the last sampled call that had it
static FILE *g_out = nullptr;
static std::string g_run;

namespace {
struct Init
{
    Init()
    {
        const char *p = std::getenv("REC_OUT");
        if (!p || !*p) return;
        g_out = std::fopen(p, "w");
        if (!g_out) {
            std::fprintf(stderr, "rec: cannot open REC_OUT=%s\n", p);
            std::abort();
        }
        static char buf[1 << 20];
        std::setvbuf(g_out, buf, _IOFBF, sizeof buf);
        const char *r = std::getenv("REC_RUN");
        g_run = r ? r : "";
        g_enabled = 1;
    }
    ~Init()
    {
        if (g_out) std::fclose(g_out);
        g_out = nullptr;
        g_enabled = 0;
    }
};
Init g_init __attribute__((init_priority(101)));
} // namespace

struct Frame
{
    uint32_t id;
    uint64_t seq;
    const void *self;
    const void *args[64];
    int nargs;
    const void *state;
    std::string this_b, args_b, state_b, ret;
    bool has_ret = false;
    std::string raised;
    size_t used = 0;
    bool failed = false;
    std::string error;
    FILE *spill = nullptr; // large before-parts wait here, not in memory, while the call runs
};

namespace {
constexpr size_t SPILL_MIN = 256u << 10;

void spill_out(Frame &f)
{
    if (f.this_b.size() + f.args_b.size() + f.state_b.size() < SPILL_MIN) return;
    f.spill = std::tmpfile();
    if (!f.spill) return;
    for (std::string *s : {&f.this_b, &f.args_b, &f.state_b}) {
        size_t n = s->size();
        std::fwrite(&n, sizeof n, 1, f.spill);
        std::fwrite(s->data(), 1, n, f.spill);
        std::string().swap(*s);
    }
}

void spill_in(Frame &f)
{
    if (!f.spill) return;
    std::rewind(f.spill);
    for (std::string *s : {&f.this_b, &f.args_b, &f.state_b}) {
        size_t n = 0;
        if (std::fread(&n, sizeof n, 1, f.spill) != 1) break;
        s->resize(n);
        if (n && std::fread(s->data(), 1, n, f.spill) != n) s->clear();
    }
    std::fclose(f.spill);
    f.spill = nullptr;
}
} // namespace

namespace {
struct Busy
{
    Busy() { ++g_busy; }
    ~Busy() { --g_busy; }
};

// Encodes one part of the record within what is left of the budget.
template <class F> std::string part(Frame &f, F &&body)
{
    // Past the limit nothing more is encoded: too_big then holds the bytes counted up to the
    // point where the walk stopped, a lower bound of the record's size.
    if (f.used > LIMIT) return std::string();
    W w;
    w.limit = LIMIT - f.used;
    body(w);
    f.used += w.n;
    if (w.over()) return std::string();
    return std::move(w.s);
}

void enc_state(const FnInfo &fi, W &w, const void *state)
{
    w.c('{');
    for (uint32_t i = 0; i < fi.nsf; ++i) {
        const SfInfo &s = g_sf[fi.sf[i]];
        if (w.over()) return;
        if (i) w.c(',');
        w.str(s.key);
        w.c(':');
        if (state) s.enc(w, state);
        else w.null();
    }
    w.c('}');
}

void before(Frame &f)
{
    const FnInfo &fi = g_fn[f.id];
    f.this_b = part(f, [&](W &w) {
        if (fi.self == 1 && f.self) fi.enc(0, w, f.self, f.args, nullptr);
        else w.null();
    });
    f.args_b = part(f, [&](W &w) { fi.enc(1, w, f.self, f.args, nullptr); });
    f.state_b = part(f, [&](W &w) { enc_state(fi, w, f.state); });
}

std::string what_of_current()
{
    std::string type = "unknown";
    if (std::type_info *t = abi::__cxa_current_exception_type()) {
        int st = 0;
        char *d = abi::__cxa_demangle(t->name(), nullptr, nullptr, &st);
        type = (st == 0 && d) ? d : t->name();
        std::free(d);
    }
    std::string msg;
    try {
        throw;
    } catch (std::exception const &e) {
        msg = e.what();
    } catch (...) {
    }
    return type + ": " + msg;
}
} // namespace

Frame *open(uint32_t id, uint64_t seq, const void *self, std::initializer_list<const void *> args) noexcept
{
    if (!g_out) return nullptr;
    const FnInfo &fi = g_fn[id];
    if (!fi.enc) return nullptr;
    Busy busy;
    ++g_taken[id];
    Frame *f = new (std::nothrow) Frame;
    if (!f) return nullptr;
    f->id = id;
    f->seq = seq;
    f->self = self;
    f->nargs = 0;
    for (const void *a : args)
        if (f->nargs < 64) f->args[f->nargs++] = a;
    if (fi.state_arg >= 0 && fi.state_arg < f->nargs) g_state = f->args[fi.state_arg];
    f->state = g_state;
    try {
        before(*f);
        spill_out(*f);
    } catch (std::exception const &e) {
        f->failed = true;
        f->error = e.what();
    } catch (...) {
        f->failed = true;
        f->error = "unknown";
    }
    return f;
}

void ret(Frame *f, const void *value) noexcept
{
    Busy busy;
    const FnInfo &fi = g_fn[f->id];
    try {
        f->ret = part(*f, [&](W &w) { fi.enc(2, w, f->self, f->args, value); });
        f->has_ret = true;
    } catch (...) {
        f->failed = true;
        f->error = "ret";
    }
}

void raise(Frame *f) noexcept
{
    Busy busy;
    try {
        f->raised = what_of_current();
    } catch (...) {
        f->raised = "unknown: ";
    }
}

void close(Frame *f) noexcept
{
    Busy busy;
    const FnInfo &fi = g_fn[f->id];
    std::string this_a, args_a, state_a;
    try {
        this_a = part(*f, [&](W &w) {
            if (fi.self && f->self) fi.enc(0, w, f->self, f->args, nullptr);
            else w.null();
        });
        args_a = part(*f, [&](W &w) { fi.enc(1, w, f->self, f->args, nullptr); });
        state_a = part(*f, [&](W &w) { enc_state(fi, w, f->state); });
        spill_in(*f);
    } catch (std::exception const &e) {
        f->failed = true;
        f->error = e.what();
    } catch (...) {
        f->failed = true;
        f->error = "unknown";
    }
    W head;
    head.limit = (size_t)-1;
    head.raw("{\"f\":");
    head.str(fi.fid);
    head.raw(",\"run\":");
    head.str(g_run);
    head.raw(",\"seq\":");
    head.u64(f->seq);
    std::string line = std::move(head.s);
    if (f->failed) {
        W e;
        e.limit = (size_t)-1;
        e.str(f->error);
        line += ",\"rec_error\":" + e.s + "}\n";
    } else if (f->used + 256 + g_run.size() + f->raised.size() > LIMIT) {
        line += ",\"too_big\":" + std::to_string(f->used + f->raised.size()) + "}\n";
    } else {
        std::string raised = "null";
        if (!f->raised.empty()) {
            W r;
            r.limit = (size_t)-1;
            r.str(f->raised);
            raised = r.s;
        }
        line.reserve(line.size() + f->used + 256);
        line += ",\"this_before\":";
        line += f->this_b;
        line += ",\"this_after\":";
        line += this_a;
        line += ",\"args_before\":";
        line += f->args_b;
        line += ",\"args_after\":";
        line += args_a;
        line += ",\"state_before\":";
        line += f->state_b;
        line += ",\"state_after\":";
        line += state_a;
        line += ",\"ret\":";
        if (fi.ret == 1 && f->has_ret) line += f->ret;
        else if (fi.ret == 2) line += "{\"$opaque\":\"result not captured\"}";
        else line += "null";
        line += ",\"raised\":";
        line += raised;
        line += "}\n";
    }
    if (g_out) std::fwrite(line.data(), 1, line.size(), g_out);
    if (f->spill) std::fclose(f->spill);
    delete f;
}

} // namespace rec

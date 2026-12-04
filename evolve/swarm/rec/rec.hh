// Recording runtime for the swarm benchmark's oracle (evolve/swarm/record.py).
//
// record.py renames every function of a slice to <name>__rec and adds a wrapper under the
// original name that opens a rec::Frame, encodes the arguments (and the object and the state it
// may change), calls the original, encodes what it changed and returned, and writes one JSON line
// to $REC_LOG when the frame closes. Calls made inside the original go through the wrappers too,
// so every call is a record, with its parent's id; a call made while a function-typed argument
// is being evaluated also carries the index of that evaluation (`via`).
#pragma once
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <functional>
#include <map>
#include <set>
#include <string>
#include <string_view>
#include <type_traits>
#include <unordered_map>
#include <utility>
#include <vector>

#include <nlohmann/json.hpp>

namespace rec {
using J = nlohmann::json;

// Strings longer than this are written once to the blob file and referenced by hash.
constexpr size_t BLOB_MIN = 160;

inline FILE *log_file()
{
    static FILE *f = [] {
        const char *p = std::getenv("REC_LOG");
        FILE *g = p ? std::fopen(p, "w") : nullptr;
        if (!g) {
            std::fprintf(stderr, "rec: REC_LOG is not set or cannot be opened\n");
            std::abort();
        }
        return g;
    }();
    return f;
}

inline std::set<std::string> &blobs_written()
{
    static std::set<std::string> s;
    return s;
}

inline J str(std::string_view s)
{
    if (s.size() < BLOB_MIN) return J(std::string(s));
    uint64_t h = 1469598103934665603ULL; // FNV-1a
    for (unsigned char c : s) {
        h ^= c;
        h *= 1099511628211ULL;
    }
    char key[32];
    std::snprintf(key, sizeof key, "%016llx", (unsigned long long)h);
    if (blobs_written().insert(key).second) {
        J b = {{"blob", key}, {"text", std::string(s)}};
        std::fprintf(log_file(), "%s\n", b.dump(-1, ' ', false, J::error_handler_t::replace).c_str());
    }
    return J{{"$str", key}};
}

// Floats: JSON numbers, except the values JSON has no number for.
inline J num(double d)
{
    // The markers of src/mojo/json.mojo, which the judge's Mojo side writes.
    if (std::isnan(d)) return J{{"$num", "NaN"}};
    if (std::isinf(d)) return J{{"$num", d > 0 ? "Infinity" : "-Infinity"}};
    if (d == 0.0 && std::signbit(d)) return J{{"$num", "-0"}};
    return J(d);
}

inline J enc(double d) { return num(d); }
inline J enc(float d) { return num(d); }
inline J enc(bool b) { return J(b); }
inline J enc(char c) { return str(std::string_view(&c, 1)); }
inline J enc(const std::string &s) { return str(s); }
inline J enc(std::string_view s) { return str(s); }
inline J enc(const char *s) { return str(s); }
// JSON values the slice builds: numbers JSON cannot hold become $num markers at any depth.
inline J enc_json(const J &j)
{
    if (j.is_number_float()) return num(j.get<double>());
    if (j.is_array()) {
        J a = J::array();
        for (auto const &x : j) a.push_back(enc_json(x));
        return a;
    }
    if (j.is_object()) {
        J o = J::object();
        for (auto const &kv : j.items()) o[kv.key()] = enc_json(kv.value());
        return o;
    }
    if (j.is_string()) return str(j.get_ref<const std::string &>());
    return j;
}
// A large JSON argument (IdfParser's schema) is written once to the blob file, like a long string.
constexpr size_t JSON_BLOB_MIN = 512;
inline J enc(const J &j)
{
    J e = enc_json(j);
    if (!e.is_structured()) return e;
    std::string d = e.dump(-1, ' ', false, J::error_handler_t::replace);
    if (d.size() < JSON_BLOB_MIN) return e;
    uint64_t h = 1469598103934665603ULL; // FNV-1a
    for (unsigned char c : d) {
        h ^= c;
        h *= 1099511628211ULL;
    }
    char key[32];
    std::snprintf(key, sizeof key, "j%015llx", (unsigned long long)(h >> 4));
    if (blobs_written().insert(key).second) {
        J b = {{"blob", key}, {"json", e}};
        std::fprintf(log_file(), "%s\n", b.dump(-1, ' ', false, J::error_handler_t::replace).c_str());
    }
    return J{{"$json", key}};
}
template <class T, std::enable_if_t<std::is_integral_v<T> && !std::is_same_v<T, bool> && !std::is_same_v<T, char>, int> = 0>
J enc(T v) { return J(v); }
template <class T, std::enable_if_t<std::is_enum_v<T>, int> = 0> J enc(T v) { return J((long long)v); }
template <size_t N> J enc(const char (&s)[N]) { return str(std::string_view(s, strnlen(s, N))); }
template <class A, class B> J enc(const std::pair<A, B> &p);
template <class T> J enc(const std::vector<T> &v);
template <class K, class V> J enc(const std::unordered_map<K, V> &m);
template <class K, class V> J enc(const std::map<K, V> &m);
template <class A, class B> J enc(const std::pair<A, B> &p) { return J::array({enc(p.first), enc(p.second)}); }
template <class T> J enc(const std::vector<T> &v)
{
    J a = J::array();
    for (auto const &x : v) a.push_back(enc(x));
    return a;
}
template <class K, class V> J enc(const std::unordered_map<K, V> &m)
{
    std::map<std::string, J> sorted;
    for (auto const &kv : m) sorted[std::string(kv.first)] = enc(kv.second);
    J o = J::object();
    for (auto const &kv : sorted) o[kv.first] = kv.second;
    return o;
}
template <class K, class V> J enc(const std::map<K, V> &m)
{
    J o = J::object();
    for (auto const &kv : m) o[std::string(kv.first)] = enc(kv.second);
    return o;
}

struct Frame;
inline std::vector<Frame *> &stack()
{
    static std::vector<Frame *> s;
    return s;
}
inline long &next_id()
{
    static long n = 0;
    return n;
}

struct Frame
{
    J r;
    int cur_eval = -1;
    int n_evals = 0;
    explicit Frame(const char *fn)
    {
        r = J::object();
        r["id"] = ++next_id();
        auto &s = stack();
        r["parent"] = s.empty() ? J(nullptr) : s.back()->r["id"];
        r["via"] = s.empty() ? J(nullptr) : J(s.back()->cur_eval);
        r["caller"] = s.empty() ? J(nullptr) : s.back()->r["fn"];
        r["fn"] = fn;
        for (const char *k : {"args", "self", "args_after", "self_after", "state", "state_after", "out", "raised"})
            r[k] = nullptr;
        r["evals"] = J::array();
        s.push_back(this);
    }
    ~Frame()
    {
        stack().pop_back();
        std::fprintf(log_file(), "%s\n", r.dump(-1, ' ', false, J::error_handler_t::replace).c_str());
    }
    // A function-typed argument, evaluated once more: calls made inside carry this index.
    template <class R, class... A> std::function<R(A...)> watch(const std::function<R(A...)> &f)
    {
        return [this, &f](A... a) -> R {
            int prev = cur_eval;
            cur_eval = n_evals++;
            R y = f(a...);
            J e = J::array();
            (e.push_back(enc(a)), ...);
            r["evals"].push_back(J::array({e.size() == 1 ? e[0] : e, enc(y)}));
            cur_eval = prev;
            return y;
        };
    }
};

inline const char *what(std::exception_ptr p)
{
    static std::string m;
    try {
        std::rethrow_exception(p);
    } catch (std::exception const &e) {
        m = e.what();
    } catch (...) {
        m = "unknown exception";
    }
    return m.c_str();
}
} // namespace rec
// The slice's state encoder, rec::enc_state(EnergyPlusData const&), is in rec_slice.hh, which
// record.py includes in the sources only: headers include this file alone.

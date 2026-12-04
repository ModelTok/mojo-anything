// Value encoders of the EnergyPlus recorder (evolve/whole/RECORDING.md "Values").
//
// Included by the generated units after every EnergyPlus header and after the generated
// declarations `void enc_rec(W&, const X&)` of the records, which `enc` finds by overload.
#pragma once
#include <array>
#include <atomic>
#include <cstring>
#include <deque>
#include <filesystem>
#include <functional>
#include <list>
#include <map>
#include <memory>
#include <optional>
#include <set>
#include <string>
#include <string_view>
#include <tuple>
#include <type_traits>
#include <typeinfo>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <variant>
#include <vector>

#include <ObjexxFCL/Array.hh>
#include <ObjexxFCL/Optional.hh>
#include <nlohmann/json.hpp>

#include "rec_w.hh"

namespace EnergyPlus {
struct EnergyPlusData;
}

namespace rec {

template <class T> constexpr std::string_view tname()
{
    std::string_view p = __PRETTY_FUNCTION__;
    auto b = p.find("T = ");
    if (b == std::string_view::npos) return p;
    b += 4;
    auto e = p.find_first_of(";]", b);
    return p.substr(b, e - b);
}

template <class T> using cp = const T *;

template <class T, template <class...> class Tmpl> struct is_spec : std::false_type
{
};
template <template <class...> class Tmpl, class... A> struct is_spec<Tmpl<A...>, Tmpl> : std::true_type
{
};

template <class T, class = void> struct has_rec : std::false_type
{
};
template <class T>
struct has_rec<T, std::void_t<decltype(static_cast<void (*)(W &, const T &)>(&enc_rec))>> : std::true_type
{
};

template <class T, class = void> struct complete : std::false_type
{
};
template <class T> struct complete<T, std::void_t<decltype(sizeof(T))>> : std::true_type
{
};

template <class T, class = void> struct iterable : std::false_type
{
};
template <class T>
struct iterable<T, std::void_t<decltype(std::begin(std::declval<const T &>())), decltype(std::end(std::declval<const T &>()))>>
    : std::true_type
{
};

template <class T, class = void> struct maplike : std::false_type
{
};
template <class T> struct maplike<T, std::void_t<typename T::key_type, typename T::mapped_type>> : std::true_type
{
};

template <class T, class = void> struct tuplelike : std::false_type
{
};
template <class T> struct tuplelike<T, std::void_t<decltype(std::tuple_size<T>::value)>> : std::true_type
{
};

// A pointer to a record that some module state container holds: generated
// `bool enc_ptr(W&, const P*)` writes {"$ptr": "<container key>[<position>]"} when found.
template <class T, class = void> struct has_ptr : std::false_type
{
};
template <class T>
struct has_ptr<T, std::void_t<decltype(static_cast<bool (*)(W &, const T *)>(&enc_ptr))>> : std::true_type
{
};

// Position of p in a container: of the element itself, or of the element that holds or is p.
template <class C, class P> long find_pos(const C &c, const P *p)
{
    long i = 0;
    for (auto const &e : c) {
        using E = std::remove_cv_t<std::remove_reference_t<decltype(e)>>;
        if constexpr (std::is_pointer_v<E>) {
            if ((const void *)e == (const void *)p) return i;
        } else if constexpr (is_spec<E, std::unique_ptr>::value || is_spec<E, std::shared_ptr>::value) {
            if ((const void *)e.get() == (const void *)p) return i;
        } else {
            if ((const void *)&e == (const void *)p) return i;
        }
        ++i;
    }
    return -1;
}
inline void ptr_path(W &w, const char *key, long pos)
{
    char b[24];
    int k = std::snprintf(b, sizeof b, "[%ld]", pos);
    w.raw("{\"$ptr\":\"");
    w.raw(key, std::strlen(key));
    w.raw(b, (size_t)k);
    w.raw("\"}");
}

template <class T> void enc(W &w, const T &v);

// Polymorphic records: generated `void enc_dyn(W&, const Base&)` tries the derived records,
// most derived first, and writes the dynamic type's fields with "$type" as the first key.
template <class T, class = void> struct has_dyn : std::false_type
{
};
template <class T>
struct has_dyn<T, std::void_t<decltype(static_cast<void (*)(W &, const T &)>(&enc_dyn))>> : std::true_type
{
};

template <class D, class B> bool enc_as(W &w, const B &v, const char *name)
{
    if (typeid(v) != typeid(D)) return false;
    size_t pos = w.s.size();
    size_t n0 = w.n;
    bool stored = n0 < w.limit;
    enc(w, (const D &)v);
    std::string tag = std::string("\"$type\":\"") + name + "\"";
    bool empty = stored && pos + 1 < w.s.size() && w.s[pos + 1] == '}';
    if (!empty) tag += ',';
    w.n += tag.size();
    if (stored && w.n <= w.limit && pos < w.s.size()) w.s.insert(pos + 1, tag);
    return true;
}

template <class P> void enc_obj(W &w, const P &v)
{
    if constexpr (has_dyn<P>::value) enc_dyn(w, v);
    else enc(w, v);
}

// A state container that owns its objects through raw pointers (vector<Schedule*>,
// Array1D<Curve*>): the objects are written, not pointers to themselves.
template <class E> void enc_owned_elem(W &w, const E &e)
{
    if constexpr (std::is_pointer_v<E>) {
        if (!e) w.null();
        else enc_obj(w, *e);
    } else {
        enc(w, e);
    }
}
template <class C> void enc_owned(W &w, const C &c)
{
    ++w.depth;
    if constexpr (std::is_base_of_v<ObjexxFCL::BArray, C>) {
        if (!c.allocated()) {
            w.raw("{\"l\":[],\"u\":[],\"a\":[]}");
        } else {
            int r = c.rank();
            w.raw("{\"l\":[");
            for (int d = 1; d <= r; ++d) {
                if (d > 1) w.c(',');
                w.i64(c.l(d));
            }
            w.raw("],\"u\":[");
            for (int d = 1; d <= r; ++d) {
                if (d > 1) w.c(',');
                w.i64(c.u(d));
            }
            w.raw("],\"a\":[");
            for (size_t i = 0, n = c.size(); i < n; ++i) {
                if (i) w.c(',');
                if (w.over()) break;
                enc_owned_elem(w, c[i]);
            }
            w.raw("]}");
        }
    } else {
        w.c('[');
        bool first = true;
        for (auto const &e : c) {
            if (!first) w.c(',');
            first = false;
            if (w.over()) break;
            enc_owned_elem(w, e);
        }
        w.c(']');
    }
    --w.depth;
}

template <class T, size_t... I> void enc_tuple(W &w, const T &v, std::index_sequence<I...>)
{
    w.c('[');
    ((I ? w.c(',') : void(), enc(w, std::get<I>(v))), ...);
    w.c(']');
}

template <class T> void enc_array(W &w, const ObjexxFCL::Array<T> &v)
{
    if (!v.allocated()) {
        w.raw("{\"l\":[],\"u\":[],\"a\":[]}");
        return;
    }
    int r = v.rank();
    w.raw("{\"l\":[");
    for (int d = 1; d <= r; ++d) {
        if (d > 1) w.c(',');
        w.i64(v.l(d));
    }
    w.raw("],\"u\":[");
    for (int d = 1; d <= r; ++d) {
        if (d > 1) w.c(',');
        w.i64(v.u(d));
    }
    w.raw("],\"a\":[");
    for (size_t i = 0, n = v.size(); i < n; ++i) {
        if (i) w.c(',');
        if (w.over()) return;
        enc(w, v[i]);
    }
    w.raw("]}");
}

template <class T> void enc(W &w, const T &v)
{
    using U = std::remove_cv_t<T>;
    if (w.depth > 64) {
        w.opaque("depth");
        return;
    }
    if constexpr (std::is_same_v<U, EnergyPlus::EnergyPlusData>) {
        w.null();
    } else if constexpr (std::is_same_v<U, bool>) {
        w.boolean(v);
    } else if constexpr (std::is_same_v<U, double> || std::is_same_v<U, long double>) {
        w.f64((double)v);
    } else if constexpr (std::is_same_v<U, float>) {
        w.f32(v);
    } else if constexpr (std::is_enum_v<U>) {
        using I = std::underlying_type_t<U>;
        if constexpr (std::is_signed_v<I>) w.i64((long long)v);
        else w.u64((unsigned long long)v);
    } else if constexpr (std::is_integral_v<U>) {
        if constexpr (std::is_signed_v<U>) w.i64((long long)v);
        else w.u64((unsigned long long)v);
    } else if constexpr (std::is_same_v<U, std::string> || std::is_same_v<U, std::string_view>) {
        w.str(v);
    } else if constexpr (std::is_same_v<U, std::filesystem::path>) {
        w.str(v.native());
    } else if constexpr (std::is_array_v<U>) {
        if constexpr (std::is_same_v<std::remove_cv_t<std::remove_extent_t<U>>, char>) {
            w.str(std::string_view(v, strnlen(v, std::extent_v<U>)));
        } else {
            w.c('[');
            for (size_t i = 0; i < std::extent_v<U>; ++i) {
                if (i) w.c(',');
        if (w.over()) return;
                enc(w, v[i]);
            }
            w.c(']');
        }
    } else if constexpr (std::is_pointer_v<U>) {
        using P = std::remove_cv_t<std::remove_pointer_t<U>>;
        if constexpr (std::is_same_v<P, char>) {
            if (v) w.str(v);
            else w.null();
        } else if constexpr (std::is_function_v<P>) {
            w.opaque(tname<U>());
        } else {
            if constexpr (has_ptr<P>::value) {
                if (v && enc_ptr(w, v)) return;
            }
            w.raw(v ? std::string_view("{\"$ptr\":\"opaque\"}") : std::string_view("{\"$ptr\":null}"));
        }
    } else if constexpr (std::is_member_pointer_v<U> || std::is_function_v<U>) {
        w.opaque(tname<U>());
    } else if constexpr (nlohmann::detail::is_basic_json<U>::value) {
        w.opaque(tname<U>());
    } else if constexpr (is_spec<U, std::function>::value || is_spec<U, std::weak_ptr>::value ||
                         is_spec<U, std::variant>::value) {
        w.opaque(tname<U>());
    } else if constexpr (has_rec<U>::value) {
        ++w.depth;
        enc_rec(w, v);
        --w.depth;
    } else if constexpr (std::is_base_of_v<ObjexxFCL::BArray, U>) {
        ++w.depth;
        enc_array(w, v);
        --w.depth;
    } else if constexpr (is_spec<U, ObjexxFCL::Optional>::value) {
        if (v.present()) enc(w, v());
        else w.null();
    } else if constexpr (is_spec<U, std::unique_ptr>::value || is_spec<U, std::shared_ptr>::value) {
        using P = typename U::element_type;
        if (!v) w.null();
        else if constexpr (std::is_void_v<P> || !complete<P>::value) w.opaque(tname<U>());
        else if constexpr (std::is_abstract_v<P> && !has_rec<P>::value && !has_dyn<P>::value) w.opaque(tname<U>());
        else enc_obj(w, *v);
    } else if constexpr (is_spec<U, std::optional>::value) {
        if (v) enc(w, *v);
        else w.null();
    } else if constexpr (is_spec<U, std::reference_wrapper>::value) {
        enc(w, v.get());
    } else if constexpr (is_spec<U, std::atomic>::value) {
        enc(w, v.load());
    } else if constexpr (maplike<U>::value && iterable<U>::value) {
        ++w.depth;
        w.c('[');
        bool first = true;
        for (auto const &kv : v) {
            if (!first) w.c(',');
            if (w.over()) break;
            first = false;
            w.c('[');
            enc(w, kv.first);
            w.c(',');
            enc(w, kv.second);
            w.c(']');
        }
        w.c(']');
        --w.depth;
    } else if constexpr (iterable<U>::value) {
        ++w.depth;
        w.c('[');
        bool first = true;
        for (auto const &x : v) {
            if (!first) w.c(',');
            if (w.over()) break;
            first = false;
            enc(w, x);
        }
        w.c(']');
        --w.depth;
    } else if constexpr (tuplelike<U>::value) {
        enc_tuple(w, v, std::make_index_sequence<std::tuple_size<U>::value>());
    } else {
        w.opaque(tname<U>());
    }
}

} // namespace rec

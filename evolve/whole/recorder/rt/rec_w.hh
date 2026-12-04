// JSON writer of the EnergyPlus recorder (evolve/whole/RECORDING.md). Standard library only.
//
// Bytes are counted always and stored only while the count stays within `limit`: a value over the
// limit is still walked to the end so that `too_big` reports its real size.
#pragma once
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <string_view>

namespace rec {

struct W
{
    std::string s;
    size_t n = 0;          // bytes the value takes, stored or not
    size_t limit = 0;      // store while n <= limit
    int depth = 0;

    void raw(const char *p, size_t k)
    {
        n += k;
        if (n <= limit) s.append(p, k);
    }
    void raw(std::string_view v) { raw(v.data(), v.size()); }
    void c(char ch)
    {
        ++n;
        if (n <= limit) s.push_back(ch);
    }
    bool over() const { return n > limit; }

    void null() { raw("null", 4); }
    void boolean(bool b) { b ? raw("true", 4) : raw("false", 5); }
    void i64(long long v)
    {
        char b[24];
        int k = std::snprintf(b, sizeof b, "%lld", v);
        raw(b, (size_t)k);
    }
    void u64(unsigned long long v)
    {
        char b[48];
        int k = v > 0x7fffffffffffffffULL ? std::snprintf(b, sizeof b, "{\"$u64\":\"%llu\"}", v)
                                          : std::snprintf(b, sizeof b, "%llu", v);
        raw(b, (size_t)k);
    }
    void f64(double d)
    {
        if (std::isnan(d)) {
            uint64_t bits;
            std::memcpy(&bits, &d, 8);
            if (bits == 0x7ff8000000000000ULL) {
                raw("{\"$num\":\"NaN\"}");
            } else {
                char b[64];
                int k = std::snprintf(b, sizeof b, "{\"$num\":\"NaN\",\"bits\":\"0x%016llx\"}", (unsigned long long)bits);
                raw(b, (size_t)k);
            }
            return;
        }
        if (std::isinf(d)) {
            raw(d > 0 ? std::string_view("{\"$num\":\"Infinity\"}") : std::string_view("{\"$num\":\"-Infinity\"}"));
            return;
        }
        if (d == 0.0 && std::signbit(d)) {
            raw("{\"$num\":\"-0\"}");
            return;
        }
        char b[32];
        int k = std::snprintf(b, sizeof b, "%.17g", d);
        raw(b, (size_t)k);
    }
    void f32(float f)
    {
        // A float widens to double exactly, so 17 digits of the double round-trip the float too;
        // NaN payloads keep the float's own bits.
        if (std::isnan(f)) {
            uint32_t bits;
            std::memcpy(&bits, &f, 4);
            if (bits == 0x7fc00000U) {
                raw("{\"$num\":\"NaN\"}");
            } else {
                char b[48];
                int k = std::snprintf(b, sizeof b, "{\"$num\":\"NaN\",\"bits\":\"0x%08x\"}", bits);
                raw(b, (size_t)k);
            }
            return;
        }
        f64((double)f);
    }
    static bool utf8(std::string_view v)
    {
        const unsigned char *p = (const unsigned char *)v.data(), *e = p + v.size();
        while (p < e) {
            unsigned c = *p;
            if (c < 0x80) {
                ++p;
                continue;
            }
            int k;
            unsigned cp;
            if ((c & 0xE0) == 0xC0) k = 1, cp = c & 0x1F;
            else if ((c & 0xF0) == 0xE0) k = 2, cp = c & 0x0F;
            else if ((c & 0xF8) == 0xF0) k = 3, cp = c & 0x07;
            else return false;
            if (e - p <= k) return false;
            for (int i = 1; i <= k; ++i) {
                if ((p[i] & 0xC0) != 0x80) return false;
                cp = (cp << 6) | (p[i] & 0x3F);
            }
            if ((k == 1 && cp < 0x80) || (k == 2 && cp < 0x800) || (k == 3 && cp < 0x10000) || cp > 0x10FFFF ||
                (cp >= 0xD800 && cp <= 0xDFFF))
                return false;
            p += k + 1;
        }
        return true;
    }
    void str(std::string_view v)
    {
        if (!utf8(v)) {
            raw("{\"$bytes\":[");
            for (size_t i = 0; i < v.size(); ++i) {
                if (i) c(',');
                i64((unsigned char)v[i]);
            }
            raw("]}");
            return;
        }
        c('"');
        size_t run = 0;
        for (size_t i = 0; i < v.size(); ++i) {
            unsigned char ch = (unsigned char)v[i];
            if (ch >= 0x20 && ch != '"' && ch != '\\') continue;
            raw(v.data() + run, i - run);
            run = i + 1;
            switch (ch) {
            case '"': raw("\\\"", 2); break;
            case '\\': raw("\\\\", 2); break;
            case '\n': raw("\\n", 2); break;
            case '\r': raw("\\r", 2); break;
            case '\t': raw("\\t", 2); break;
            case '\b': raw("\\b", 2); break;
            case '\f': raw("\\f", 2); break;
            default: {
                char b[8];
                std::snprintf(b, sizeof b, "\\u%04x", ch);
                raw(b, 6);
            }
            }
        }
        raw(v.data() + run, v.size() - run);
        c('"');
    }
    void opaque(std::string_view type)
    {
        raw("{\"$opaque\":");
        str(type);
        c('}');
    }
};

} // namespace rec

// The recorder's hook, included at the top of every rewritten EnergyPlus source file.
//
// Every instrumented function body starts with a rec::Guard. An unsampled call costs two counter
// increments and a compare; a sampled one (the first 8 calls of the function, then calls 16, 32,
// 64, ... up to 32 records per function and run) encodes `this`, the arguments and the module
// state the function may touch on entry, and again on exit, with the result or the exception.
// The encoders live in generated units (rec_g*.cc); this header names no EnergyPlus type.
#pragma once
#include <cstdint>
#include <initializer_list>
#include <memory>
#include <utility>

namespace rec {

extern uint32_t g_cnt[];   // calls per function id
extern uint8_t g_taken[];  // records written per function id
extern uint64_t g_seq;     // every instrumented call
extern int g_busy;         // non-zero while encoding: calls made then are not counted
extern int g_enabled;      // REC_OUT is set

struct Frame;
Frame *open(uint32_t id, uint64_t seq, const void *self, std::initializer_list<const void *> args) noexcept;
void ret(Frame *f, const void *value) noexcept;
void raise(Frame *f) noexcept;
void close(Frame *f) noexcept;

template <class T> inline const void *ad(const T &v) noexcept { return (const void *)std::addressof(v); }

struct Guard
{
    Frame *f = nullptr;
    uint64_t seq = 0;
    bool hit = false;
    uint32_t id;
    explicit Guard(uint32_t i) noexcept : id(i)
    {
        if (__builtin_expect(g_busy != 0, 0)) return;
        seq = ++g_seq;
        uint32_t n = ++g_cnt[i];
        hit = __builtin_expect(g_enabled != 0, 0) && (n <= 8 || (n & (n - 1)) == 0) && g_taken[i] < 32;
    }
    void begin(const void *self, std::initializer_list<const void *> args) noexcept { f = open(id, seq, self, args); }
    template <class T> T &&ret(T &&v) noexcept
    {
        if (__builtin_expect(f != nullptr, 0)) ::rec::ret(f, (const void *)std::addressof(v));
        return std::forward<T>(v);
    }
    void raise() noexcept
    {
        if (f) ::rec::raise(f);
    }
    ~Guard()
    {
        if (__builtin_expect(f != nullptr, 0)) close(f);
    }
    Guard(const Guard &) = delete;
    Guard &operator=(const Guard &) = delete;
};

} // namespace rec

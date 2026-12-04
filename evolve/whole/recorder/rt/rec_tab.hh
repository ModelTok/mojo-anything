// Tables shared by the recorder runtime (rec_rt.cc) and the generated encoder units.
#pragma once
#include <cstdint>

#include "rec_w.hh"

namespace rec {

// what: 0 = `this`, 1 = the argument array, 2 = the result (value points at it)
using FnEnc = void (*)(int what, W &w, const void *self, const void *const *args, const void *value);
using SfEnc = void (*)(W &w, const void *state);

struct FnInfo
{
    const char *fid;   // "F123"
    FnEnc enc;         // null when the function is not instrumented
    int nargs;
    int state_arg;     // index of the EnergyPlusData& parameter, or -1
    int self;          // 0 none, 1 method, 2 constructor (no `this` before)
    int ret;           // 0 void, 1 captured, 2 not captured
    const uint32_t *sf; // state fields (indices into g_sf), sorted by key
    uint32_t nsf;
};

struct SfInfo
{
    const char *key; // "<module data struct>::<field>"
    SfEnc enc;
};

extern const FnInfo g_fn[];
extern const uint32_t g_nfn;
extern const SfInfo g_sf[];
extern const uint32_t g_nsf;

constexpr size_t LIMIT = 16u << 20; // a call record over 16 MB is written as too_big (owner: raised from 4 MB)

} // namespace rec

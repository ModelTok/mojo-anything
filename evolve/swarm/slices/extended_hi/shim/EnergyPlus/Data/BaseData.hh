// Shim for recording: the part of EnergyPlus's BaseData.hh the slice uses.
#pragma once
#include <array>
#include <string>
#include <string_view>

namespace EnergyPlus {
struct EnergyPlusData;
struct BaseGlobalStruct
{
    virtual void init_constant_state(EnergyPlusData &) {}
    virtual void init_state(EnergyPlusData &) {}
    virtual void clear_state() {}
    virtual ~BaseGlobalStruct() = default;
};
} // namespace EnergyPlus

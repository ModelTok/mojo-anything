// Shim for recording: the declaration of General::SolveRoot (its definition is extracted from
// General.cc by record.py).
#pragma once
#include <functional>

#include <EnergyPlus/EnergyPlus.hh>

namespace EnergyPlus {
struct EnergyPlusData;
namespace General {
    constexpr int SOLVEROOT_ERROR_INIT = -2;
    constexpr int SOLVEROOT_ERROR_ITER = -1;
    void SolveRoot(const EnergyPlusData &state,
                   Real64 Eps,
                   int MaxIte,
                   int &Flag,
                   Real64 &XRes,
                   const std::function<Real64(Real64)> &f,
                   Real64 X_0,
                   Real64 X_1);
} // namespace General
} // namespace EnergyPlus

// The state ExtendedHeatIndex reads and writes: the root finder's settings.
#pragma once
#include <EnergyPlus/Data/EnergyPlusData.hh>

namespace rec {
inline J enc_state(EnergyPlus::EnergyPlusData const &s)
{
    return J{{"rootAlgo", (long long)s.dataRootFinder->rootAlgo}, {"NumOfIter", s.dataRootFinder->NumOfIter}};
}
} // namespace rec

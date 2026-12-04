// Shim for recording: EnergyPlusData with the one member the slice reads.
#pragma once
#include <memory>

#include <EnergyPlus/HVACSystemRootFindingAlgorithm.hh>

namespace EnergyPlus {
struct EnergyPlusData
{
    std::unique_ptr<RootFindingData> dataRootFinder = std::make_unique<RootFindingData>();
};
} // namespace EnergyPlus

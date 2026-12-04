// Drives ExtendedHeatIndex for recording: the inputs of tst/EnergyPlus/unit/ExtendedHI.unit.cc
// (a subset of each grid) plus the edges the unit tests skip: T == 0, T below the triple point,
// Rs == 0.0387 exactly, and every root-finding algorithm, so each branch of SolveRoot is reached.
#include <EnergyPlus/Data/EnergyPlusData.hh>
#include <EnergyPlus/ExtendedHeatIndex.hh>
#include <EnergyPlus/HVACSystemRootFindingAlgorithm.hh>

namespace EnergyPlus::ExtendedHI {
Real64 find_eqvar_dTcdt(EnergyPlusData &state, Real64 const Ta, Real64 const RH);
}

using namespace EnergyPlus;
using namespace EnergyPlus::ExtendedHI;

int main()
{
    EnergyPlusData state;
    for (double T : {0.0, 150.0, 200.0, 250.0, 273.16, 280.0, 300.0, 310.0, 330.0, 370.0}) {
        pvstar(T);
        Le(T);
    }
    for (double T : {200.0, 250.0, 300.0, 370.0})
        for (double P : {1.0, 1000.0, 10000.0})
            Qv(T, P);
    for (double Rs : {0.0387, 0.5, 1.0, 1.2, 0.0})
        Zs(Rs);
    for (double a : {240.0, 300.0, 360.0})
        for (double b : {240.0, 300.0, 360.0}) {
            Ra(a, b);
            Ra_bar(a, b);
            Ra_un(a, b);
        }
    for (double Ta : {240.0, 280.0, 300.0, 320.0, 340.0, 360.0})
        for (double RH : {0.0, 0.4, 1.0}) {
            find_eqvar_phi(state, Ta, RH);
            find_eqvar_Rf(state, Ta, RH);
            find_eqvar_rs(state, Ta, RH);
            find_eqvar_dTcdt(state, Ta, RH);
            EqvarName name = EqvarName::Invalid;
            find_eqvar_name_and_value(state, Ta, RH, name);
        }
    for (int algo = 0; algo < (int)RootAlgo::Num; ++algo) {
        state.dataRootFinder->rootAlgo = (RootAlgo)algo;
        find_eqvar_phi(state, 300.0, 0.5);
        find_eqvar_Rf(state, 250.0, 0.5);
    }
    state.dataRootFinder->rootAlgo = RootAlgo::Bisection;
    for (double v : {30.0, 34.0, 38.0})
        find_T(state, EqvarName::Rf, v);
    for (double v : {0.01, 0.02, 0.03})
        find_T(state, EqvarName::Rs, v);
    for (double v : {0.86, 0.90, 0.96})
        find_T(state, EqvarName::Phi, v);
    for (double v : {0.01, 0.05, 0.09})
        find_T(state, EqvarName::DTcdt, v);
    for (RootAlgo algo : {RootAlgo::RegulaFalsi, RootAlgo::Bisection}) {
        state.dataRootFinder->rootAlgo = algo;
        for (double T : {0.0, 200.0, 250.0, 280.0, 300.0, 310.0, 330.0, 360.0})
            for (double RH : {0.0, 0.5, 1.0})
                heatindex(state, T, RH);
    }
    return 0;
}

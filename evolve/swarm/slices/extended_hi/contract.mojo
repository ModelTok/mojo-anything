
@fieldwise_init
struct RootAlgo(Copyable, Movable, Equatable, ImplicitlyCopyable):
    """C++ enum EnergyPlus::RootAlgo."""
    var value: Int
    comptime Invalid = RootAlgo(-1)
    comptime RegulaFalsi = RootAlgo(0)
    comptime Bisection = RootAlgo(1)
    comptime RegulaFalsiThenBisection = RootAlgo(2)
    comptime BisectionThenRegulaFalsi = RootAlgo(3)
    comptime Alternation = RootAlgo(4)
    comptime ShortBisectionThenRegulaFalsi = RootAlgo(5)
    comptime Num = RootAlgo(6)

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value

    def __ne__(self, other: Self) -> Bool:
        return self.value != other.value

struct RootFindingData(Copyable, Movable):
    """C++ EnergyPlus::RootFindingData."""
    var Algorithm: String
    var NumOfIter: Int
    var rootAlgo: RootAlgo

    def __init__(out self):
        self.Algorithm = String("")
        self.NumOfIter = 5
        self.rootAlgo = RootAlgo.RegulaFalsi

struct EnergyPlusData(Copyable, Movable):
    """C++ EnergyPlus::EnergyPlusData."""
    var dataRootFinder: RootFindingData

    def __init__(out self):
        self.dataRootFinder = RootFindingData()

@fieldwise_init
struct EqvarName(Copyable, Movable, Equatable, ImplicitlyCopyable):
    """C++ enum EnergyPlus::ExtendedHI::EqvarName."""
    var value: Int
    comptime Invalid = EqvarName(-1)
    comptime Phi = EqvarName(0)
    comptime Rf = EqvarName(1)
    comptime Rs = EqvarName(2)
    comptime DTcdt = EqvarName(3)
    comptime Num = EqvarName(4)

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value

    def __ne__(self, other: Self) -> Bool:
        return self.value != other.value

comptime tol: Float64 = 1e-5  # C++ constexpr Real64 EnergyPlus::ExtendedHI::tol

comptime maxIter: Int = 100  # C++ constexpr Real64 EnergyPlus::ExtendedHI::maxIter, passed where an int is taken

def pvstar(T: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::pvstar")


def Le(T: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::Le")


def Qv(Ta: Float64, Pa: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::Qv")


def Zs(Rs: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::Zs")


def Ra(Ts: Float64, Ta: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::Ra")


def Ra_bar(Tf: Float64, Ta: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::Ra_bar")


def Ra_un(Ts: Float64, Ta: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::Ra_un")


def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::find_eqvar_phi")


def find_eqvar_Rf(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::find_eqvar_Rf")


def find_eqvar_rs(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::find_eqvar_rs")


def find_eqvar_dTcdt(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::find_eqvar_dTcdt")


def find_eqvar_name_and_value(mut state: EnergyPlusData, Ta: Float64, RH: Float64, mut varname: EqvarName) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::find_eqvar_name_and_value")


def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::find_T")


def heatindex(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    raise Error("not ported: EnergyPlus::ExtendedHI::heatindex")


def SolveRoot[F: def(Float64) raises -> Float64](state: EnergyPlusData, Eps: Float64, MaxIte: Int, mut Flag: Int, mut XRes: Float64, f: F, X_0: Float64, X_1: Float64) raises:
    raise Error("not ported: EnergyPlus::General::SolveRoot")

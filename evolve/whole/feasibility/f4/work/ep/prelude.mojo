# Placeholders for types whose Mojo translation does not exist yet (glossary, third party).

from . import libm

def libm_fabs(x: Float64) -> Float64:
    return libm.fabs(x)

def libm_acos(x: Float64) -> Float64:
    return libm.acos(x)

def libm_asin(x: Float64) -> Float64:
    return libm.asin(x)

def libm_atan(x: Float64) -> Float64:
    return libm.atan(x)

def libm_atan2(x: Float64, y: Float64) -> Float64:
    return libm.atan2(x, y)

def libm_ceil(x: Float64) -> Float64:
    return libm.ceil(x)

def libm_cos(x: Float64) -> Float64:
    return libm.cos(x)

def libm_erf(x: Float64) -> Float64:
    return libm.erf(x)

def libm_erfc(x: Float64) -> Float64:
    return libm.erfc(x)

def libm_exp(x: Float64) -> Float64:
    return libm.exp(x)

def libm_expm1(x: Float64) -> Float64:
    return libm.expm1(x)

def libm_floor(x: Float64) -> Float64:
    return libm.floor(x)

def libm_fma(x: Float64, y: Float64, z: Float64) -> Float64:
    return libm.fma(x, y, z)

def libm_fmax(x: Float64, y: Float64) -> Float64:
    return libm.fmax(x, y)

def libm_fmin(x: Float64, y: Float64) -> Float64:
    return libm.fmin(x, y)

def libm_fmod(x: Float64, y: Float64) -> Float64:
    return libm.fmod(x, y)

def libm_ldexp(x: Float64, y: Int32) -> Float64:
    return libm.ldexp(x, y)

def libm_log(x: Float64) -> Float64:
    return libm.log(x)

def libm_log10(x: Float64) -> Float64:
    return libm.log10(x)

def libm_log1p(x: Float64) -> Float64:
    return libm.log1p(x)

def libm_nextafter(x: Float64, y: Float64) -> Float64:
    return libm.nextafter(x, y)

def libm_pow(x: Float64, y: Float64) -> Float64:
    return libm.pow(x, y)

def libm_remainder(x: Float64, y: Float64) -> Float64:
    return libm.remainder(x, y)

def libm_round(x: Float64) -> Float64:
    return libm.round(x)

def libm_sin(x: Float64) -> Float64:
    return libm.sin(x)

def libm_sqrt(x: Float64) -> Float64:
    return libm.sqrt(x)

def libm_tan(x: Float64) -> Float64:
    return libm.tan(x)

def libm_tanh(x: Float64) -> Float64:
    return libm.tanh(x)

def libm_lround(x: Float64) -> Int64:
    return libm.lround(x)

def libm_frexp(x: Float64, mut e: Int32) -> Float64:
    var r = libm.frexp(x)
    e = r[1]
    return r[0]

from .objexx.Array1D import Array1D
from .objexx.Array2D import Array2D
from .objexx.Array3D import Array3D
from .objexx.Optional import ObjexxFCL__Optional
from .objexx.IndexRange import IndexRange

struct Array1[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Array2[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct EPVector[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_1(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_1000(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_1000000000(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_BlindBmDf(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_BlindFtBk(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_BlindTraAbsRef(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Btwxt__GridAxis(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Btwxt__InterpolationMethod(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Btwxt__RegularGridInterpolator(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolDfAbs___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_105_9_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolDfAbs___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_107_13_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolDfAbs___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_109_17_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolDfAbs___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_117_13_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolDfAbs___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_119_17_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolVis___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_78_9_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolVis___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_80_13_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolVis___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_84_13_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolVis___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_89_9_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolVis___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_91_13_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Construction__BlindSolVis___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_Construction_hh_95_13_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_DataSurfaces__SurfaceShade___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_DataSurfaces_hh_925_9_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_DataSurfaces__SurfaceShade___unnamed_at__home_bart_github_EnergyPlus_src_EnergyPlus_DataSurfaces_hh_949_9_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_FenestrationCommon__CSeries(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_FenestrationCommon__WavelengthRange(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Gases__CGas(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_IOFilePath(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_InputFile__ReadResult(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Kiva__Aggregator(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Kiva__Foundation(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Kiva__InputBlock(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Kiva__Instance(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Material__BlindTraAbsRef(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_MultiLayerOptics__CMultiLayerScattered(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_PyGILState_STATE(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_PythonHelpers__anon__PyWcharPath(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_ReadResult(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SingleLayerOptics__BSDFDirection(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SingleLayerOptics__CBSDFLayer(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SingleLayerOptics__CMaterial(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SingleLayerOptics__CMaterialSingleBand(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SingleLayerOptics__CScatteringLayer(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SingleLayerOptics__ICellDescription(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SpectralAveraging__CSpectralSampleData(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_SurfaceOctreeCube___8_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Tarcog__ISO15099__CBaseIGULayer(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Tarcog__ISO15099__CEnvironment(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Tarcog__ISO15099__CIGU(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Tarcog__ISO15099__CSingleSystem(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_Tarcog__ISO15099__IIGUSystem(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext___gnu_cxx____normal_iterator(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext___mbstate_t(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext__object(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_battery_state(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_battery_t(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_char_129_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_char____(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__EnergyPlus__EnergyPlusData____double__double__double__double__double_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__EnergyPlus__EnergyPlusData____double__double__double__double__double__double_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__EnergyPlus__EnergyPlusData____double__int__ObjexxFCL__Array1D(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__double_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__double__double_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__double__double__double__double_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_double__double__double__double__double__double_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_fmiStatus(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_nlohmann__basic_json(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_nlohmann__detail__iter_impl(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_re2__RE2(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_sqlite3(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_sqlite3_stmt(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_tk205__rs0001_ns__RS0001(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_tk205__rs0004_ns__LookupVariablesCoolingStruct(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_tk205__rs0004_ns__RS0004(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_type_parameter_0_0(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_valijson__Schema(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void__EnergyPlus__Error__std__basic_string(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void______char___(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void______std__basic_string(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void_____int_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void_____int__char___(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void_____void___(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void___std__basic_string(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void__int_(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_void__void___(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct Ext_wchar_t(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdArray_double__5__energyplusDataheatbalanceZoneresilience(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdBasicFormatParseContext[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdBasicIostream[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdBasicIstream[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdBasicOfstream[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdBasicOstream[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdBasicStringstream[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdChronoDuration[T0: AnyType = NoneType, T1: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdChronoSystemClock(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdChronoTimePoint[T0: AnyType = NoneType, T1: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdDeque[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdErrc(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdFilesystemPath(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdFpos[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdFunction[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdInitializerList[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdIosIostate(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdIosOpenmode(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdMap[T0: AnyType = NoneType, T1: AnyType = NoneType, T2: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdOptional[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdRatio[T0: AnyType = NoneType, T1: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdReferenceWrapper[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdSet[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdSpan[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdTuple[T0: AnyType = NoneType, T1: AnyType = NoneType, T2: AnyType = NoneType, T3: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdUnorderedMapRec[T0: AnyType = NoneType, T1: AnyType = NoneType, T2: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct StdUnorderedSet[T0: AnyType = NoneType](Copyable, Defaultable, Movable):
    def __init__(out self):
        pass

struct VoidPtr(Copyable, Defaultable, Movable):
    def __init__(out self):
        pass


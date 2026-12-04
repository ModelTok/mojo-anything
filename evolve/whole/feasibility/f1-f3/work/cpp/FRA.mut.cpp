// Standalone extract (no headers, so the same file builds for x86-64 and wasm).
using Real64 = double;
extern "C" double pow(double, double);
extern "C" double exp(double);
namespace Constant { constexpr Real64 Gravity = 9.807; } // DataGlobalConstants.hh:589
namespace std {
inline double abs(double x) { return __builtin_fabs(x); } // libstdc++ std::abs(double)
using ::pow; using ::exp;
template <class T> constexpr const T &max(const T &a, const T &b) { return (a < b) ? b : a; }
template <class T> constexpr const T &min(const T &a, const T &b) { return (b < a) ? b : a; }
// libstdc++: return std::min(std::max(__val, __lo), __hi)
template <class T> constexpr const T &clamp(const T &v, const T &lo, const T &hi) { return std::min(std::max(v, lo), hi); }
}
inline double min(double const a, double const b) { return (a < b ? a : b); } // ObjexxFCL Fmath.hh:53
inline double sign(double const x, double const y) { return (y >= 0.0 ? std::abs(x) : -std::abs(x)); } // Fmath.hh:219

extern "C" double ep_FRA(double TM, double T, double DT, double AK, double BK, double CK, double ACP, double BCP, double CCP, double AVISC, double BVISC, double CVISC, double RHOGAS)
{
 Real64 Z = 1.0;
 Real64 K = AK - BK * TM + CK * TM * TM;
 Real64 CP = ACP + BCP * TM + BCP * TM * TM;
 Real64 VISC = AVISC + BVISC * TM + BVISC * TM * TM;
 return (Constant::Gravity * RHOGAS * RHOGAS * DT * T * T * T * CP) / (VISC * K * TM * Z * Z);
}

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

extern "C" double ep_InterpolateBetweenFourValues(double X, double Y, double X1, double X2, double Y1, double Y2, double Fx1y1, double Fx1y2, double Fx2y1, double Fx2y2)
{
 Real64 InterpResult;
 InterpResult = (Fx1y1 / ((X2 - X1) * (Y2 - Y1))) * (X2 - X) * (Y2 - Y) - (Fx2y1 / ((X2 - X1) * (Y2 - Y1))) * (X - X1) * (Y2 - Y) +
 (Fx1y2 / ((X2 - X1) * (Y2 - Y1))) * (X2 - X) * (Y - Y1) + (Fx2y2 / ((X2 - X1) * (Y2 - Y1))) * (X - X1) * (Y - Y1);
 return InterpResult;
}

from std.ffi import external_call


def pvstar(T: Float64) raises -> Float64:
    # SAFETY: pow and exp of the C library, as the C++ calls; they take and return doubles only.
    var Ttrip: Float64 = 273.16
    var ptrip: Float64 = 611.65
    var E0v: Float64 = 2.3740e6
    var E0s: Float64 = 0.3337e6
    var rgasv: Float64 = 461.0
    var cvv: Float64 = 1418.0
    var cvl: Float64 = 4119.0
    var cvs: Float64 = 1861.0
    var cpv = cvv + rgasv

    if T == 0.0:
        return 0.0
    if T < Ttrip:
        return (
            ptrip
            * external_call["pow", Float64](T / Ttrip, (cpv - cvs) / rgasv)
            * external_call["exp", Float64]((E0v + E0s - (cvv - cvs) * Ttrip) / rgasv * (1.0 / Ttrip - 1.0 / T))
        )
    return (
        ptrip
        * external_call["pow", Float64](T / Ttrip, (cpv - cvl) / rgasv)
        * external_call["exp", Float64]((E0v - (cvv - cvl) * Ttrip) / rgasv * (1.0 / Ttrip - 1.0 / T))
    )

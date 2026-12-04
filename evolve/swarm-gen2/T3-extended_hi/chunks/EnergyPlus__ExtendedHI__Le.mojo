from std.math import sqrt

def Le(T: Float64) raises -> Float64:
    var Ttrip: Float64 = 273.16
    var E0v: Float64 = 2.3740e6
    var rgasv: Float64 = 461.
    var cvv: Float64 = 1418.
    var cvl: Float64 = 4119.
    return (E0v + (cvv - cvl) * (T - Ttrip) + rgasv * T)

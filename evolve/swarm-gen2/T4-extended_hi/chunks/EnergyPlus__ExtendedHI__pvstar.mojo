from math import exp, pow

def pvstar(T: Float64) raises -> Float64:
    comptime Ttrip: Float64 = 273.16
    comptime ptrip: Float64 = 611.65
    comptime E0v: Float64 = 2.3740e6
    comptime E0s: Float64 = 0.3337e6
    comptime rgasv: Float64 = 461.0
    comptime cvv: Float64 = 1418.0
    comptime cvl: Float64 = 4119.0
    comptime cvs: Float64 = 1861.0
    comptime cpv: Float64 = cvv + rgasv
    if T == 0.0:
        return 0.0
    if T < Ttrip:
        return ptrip * pow(T / Ttrip, (cpv - cvs) / rgasv) * exp((E0v + E0s - (cvv - cvs) * Ttrip) / rgasv * (1.0 / Ttrip - 1.0 / T))
    return ptrip * pow(T / Ttrip, (cpv - cvl) / rgasv) * exp((E0v - (cvv - cvl) * Ttrip) / rgasv * (1.0 / Ttrip - 1.0 / T))

from std.math import nan

def Le(T: Float64) raises -> Float64:
    comptime Ttrip: Float64 = 273.16
    comptime E0v: Float64 = 2.3740e6
    comptime rgasv: Float64 = 461.0
    comptime cvv: Float64 = 1418.0
    comptime cvl: Float64 = 4119.0
    return E0v + (cvv - cvl) * (T - Ttrip) + rgasv * T

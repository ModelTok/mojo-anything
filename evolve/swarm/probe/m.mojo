from std.ffi import external_call


def main() raises:
    # SAFETY: pow and exp from the C library take and return doubles and touch no memory.
    var a = external_call["pow", Float64](Float64(1.2), Float64(5.0))
    var b = external_call["exp", Float64](Float64(-3.1))
    print(a, b)

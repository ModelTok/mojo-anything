from std.builtin.len import len as std_len
from std.math import abs as std_abs, min as std_min


def cast_to[T: Copyable & Defaultable & Deinitable, U: Copyable & Defaultable & Deinitable](u: U) -> T:
    comptime if T == U:
        return rebind[T](u).copy()
    elif T == Int and U == Float64:
        var r = Int(rebind[Float64](u))
        return rebind[T](r).copy()
    elif T == Float64 and U == Int:
        var r = Float64(rebind[Int](u))
        return rebind[T](r).copy()
    else:
        return T()


def main():
    print(cast_to[Int, Float64](2.7), cast_to[Float64, Int](3), cast_to[String, String]("a"))
    var x: Int = 3
    var y: Scalar[DType.int] = x
    print(y, std_abs(Float64(-0.0)), std_min(Float64(1), Float64(0) / Float64(0)))

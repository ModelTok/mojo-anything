from objexx.Optional import ObjexxFCL__Optional
from objexx.Array1D import Array1D
from objexx.IndexRange import IndexRange


def f(o: ObjexxFCL__Optional[Int32] = ObjexxFCL__Optional[Int32]()):
    print("own", o.own())
    if o.present():
        o.__assign__(Int32(7))


def g(o: ObjexxFCL__Optional[Array1D[Int32]] = ObjexxFCL__Optional[Array1D[Int32]]()):
    print("own", o.own())
    if o.present():
        o()[1] = 9


def main():
    var x: Int32 = 1
    f(x)
    print(x)
    var a = Array1D[Int32](IndexRange(3))
    a[1] = 0
    g(a)
    print(a[1])

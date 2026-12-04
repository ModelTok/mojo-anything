from objexx.Array1D import Array1D
from objexx.IndexRange import IndexRange
from objexx.Optional import ObjexxFCL__Optional


def g(get: ObjexxFCL__Optional[Array1D[Int32]] = ObjexxFCL__Optional[Array1D[Int32]]()):
    var v: List[Int32] = [Int32(11), Int32(22), Int32(33)]
    get().__assign__(Int32(0))
    print("after fill", get()[1], get()[2], get()[3])
    for i in range(3):
        get()[linear=i] = v[i]
        print("w", i, get()[linear=i])
    print("in g", get()[1], get()[2], get()[3])


def main():
    var get = Array1D[Int32](IndexRange(3))
    g(get)
    print(get.size(), get[1], get[2], get[3])

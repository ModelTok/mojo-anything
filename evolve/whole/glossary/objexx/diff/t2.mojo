from objexx.Array2D import Array2D
from objexx.IndexRange import IndexRange


def main():
    var r = Array2D[Int32](IndexRange(-1, 1), IndexRange(-1, 1), [Int32(1), 2, 3, 4, 5, 6, 7, 8, 9])
    print(r[-1, -1], r[-1, 1], r[0, -1], r[1, 1], r.index(0, 0), r.is_identity())
    var A = Array2D[Float64](3, 3)
    _ = A.to_identity()
    print(A.is_identity(), A[2, 2], A[1, 2])
    for ref e in r:
        e += 1
    print(r[linear=0])

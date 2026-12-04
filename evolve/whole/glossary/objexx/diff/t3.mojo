from objexx.Array3D import Array3D
from objexx.Array3 import conformable, equal_dimensions
from objexx.IndexRange import IndexRange


def main():
    var A = Array3D[Int32](2, 2, 2, [Int32(111), 112, 121, 122, 211, 212, 221, 222])
    print(A[1, 1, 1], A[1, 2, 1], A[2, 1, 2], A[2, 2, 2], A[linear=5], A.size(), A.rank())
    var B = Array3D[Float64](A)
    print(B[2, 2, 1], conformable(A, B), equal_dimensions(A, B))
    _ = A.dimension(IndexRange(0, 1), 3, IndexRange(-1, 0), Int32(7))
    print(A[0, 3, -1], A.size(), A.l(3))

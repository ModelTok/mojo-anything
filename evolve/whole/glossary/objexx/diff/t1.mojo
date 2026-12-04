from objexx.Array1D import Array1D, Array1D_int, Array1D_string, swap_
from objexx.IndexRange import IndexRange


def main():
    var A = Array1D[Int32](IndexRange(1, 5), [Int32(11), 22, 33, 44, 55])
    _ = A.redimension(IndexRange(3, 7))
    print(A.l(), A.u(), A[3], A[4], A[5], A[6], A[7], A.capacity())
    var B = Array1D[Int32](5, 1)
    _ = B.redimension(IndexRange(-1, 4), 2)
    for ref e in B:
        print(e, end=" ")
    print()
    var C = Array1D[Int32]([Int32(1), 2, 3, 4, 5])
    _ = C.push_back(6)
    print(C.size(), C.capacity(), C[6], C[linear=0])
    var c6 = C[6]
    _ = C.insert(C.begin(), c6)
    print(C[1], C[2], C.size())
    var D = Array1D[Int32]([Int32(1), 5])
    print(D.l(), D.u(), D.size())
    var S = Array1D[String](3, String("ab"))
    S[2] = "x"
    var S2 = S.copy()
    S2.__assign__(String("q"))
    print(S[1], S[2], S2[3])
    var F = Array1D[Float64](D)
    print(F.size())

    @__parameter
    def init(mut a: Array1D[Int32]):
        for i in range(a.l(), a.u() + 1):
            a[i] = Int32(i * 11)

    var G = Array1D[Int32].__init__[init](IndexRange(4, 6))
    _ = G.dimension[init](IndexRange(1, 2))
    print(G[1], G[2])
    for e in C.__reversed__():
        print(e, end=" ")
    print()

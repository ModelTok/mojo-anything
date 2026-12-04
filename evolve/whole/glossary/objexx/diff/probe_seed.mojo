from objexx.Array1D import Array1D
from objexx.IndexRange import IndexRange
from objexx.Omit import Omit
from objexx.random import RANDOM_SEED


def main():
    var put = Array1D[Int32]([Int32(11), Int32(22), Int32(33)])
    print(put.size(), put.l(), put.u(), put[1], put[3])
    var get = Array1D[Int32](IndexRange(3))
    RANDOM_SEED(Omit(), put)
    RANDOM_SEED(Omit(), Omit(), get)
    print(get.size(), get[1], get[2], get[3])

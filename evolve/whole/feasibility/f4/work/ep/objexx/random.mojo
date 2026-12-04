# random: Random Number Functions (ObjexxFCL/random.hh, random.cc)
#
# The C++ keeps a file-scope std::default_random_engine and a function-static seed vector.
# Mojo has no global variables: both live in one process-wide _Global. The engine and its
# helpers reproduce libstdc++ 13 exactly (default_random_engine is minstd_rand0,
# uniform_real_distribution< double >( 0, 1 ) draws std::generate_canonical< double, 53 >,
# seeding goes through std::seed_seq), so a seeded sequence matches the C++ bit for bit.

from std.ffi import _Global, external_call
from std.os import abort
from .Array1D import Array1D
from .Optional import ObjexxFCL__Optional


# std::minstd_rand0 ( linear_congruential_engine< uint_fast32_t, 16807, 0, 2147483647 > )
struct _minstd_rand0(Copyable, Movable):
    comptime multiplier: UInt64 = 16807
    comptime modulus: UInt64 = 2147483647
    comptime default_seed: UInt64 = 1
    var x_: UInt64

    def __init__(out self):
        self.x_ = Self.default_seed

    # seed( result_type s )
    def seed(mut self, s: UInt64):
        if s % Self.modulus == 0:
            self.x_ = 1
        else:
            self.x_ = s % Self.modulus

    # seed( seed_seq & q ): k = ( __lg( m ) + 31 ) / 32 = 1, so arr[ 4 ] and sum = arr[ 3 ]
    def seed(mut self, v: List[Int32]):
        var arr = _seed_seq_generate(v, 4)
        self.seed(UInt64(arr[3]))

    # operator()
    def next(mut self) -> UInt64:
        self.x_ = (Self.multiplier * self.x_) % Self.modulus
        return self.x_


# std::seed_seq( v.begin(), v.end() ).generate( arr, arr + n )  (libstdc++ 13)
def _seed_seq_generate(seeds: List[Int32], n: Int) -> List[UInt32]:
    var v = List[UInt32]()
    for x in seeds:
        v.append(UInt32(x.cast[DType.uint32]()))
    var b = List[UInt32](length=n, fill=UInt32(0x8B8B8B8B))
    var s = len(v)
    var t = 11 if n >= 623 else (7 if n >= 68 else (5 if n >= 39 else (3 if n >= 7 else (n - 1) // 2)))
    var p = (n - t) // 2
    var q = p + t
    var m = max(s + 1, n)
    # k == 0
    var r1: UInt32 = 1371501266
    var r2: UInt32 = r1 + UInt32(s)
    b[p] += r1
    b[q] = b[q] + r2
    b[0] = r2
    for k in range(1, s + 1):
        var kn = k % n
        var kpn = (k + p) % n
        var kqn = (k + q) % n
        var arg = b[kn] ^ b[kpn] ^ b[(k - 1) % n]
        var a1: UInt32 = 1664525 * (arg ^ (arg >> 27))
        var a2: UInt32 = a1 + UInt32(kn) + v[k - 1]
        b[kpn] = b[kpn] + a1
        b[kqn] = b[kqn] + a2
        b[kn] = a2
    for k in range(s + 1, m):
        var kn = k % n
        var kpn = (k + p) % n
        var kqn = (k + q) % n
        var arg = b[kn] ^ b[kpn] ^ b[(k - 1) % n]
        var a1: UInt32 = 1664525 * (arg ^ (arg >> 27))
        var a2: UInt32 = a1 + UInt32(kn)
        b[kpn] = b[kpn] + a1
        b[kqn] = b[kqn] + a2
        b[kn] = a2
    for k in range(m, m + n):
        var kn = k % n
        var kpn = (k + p) % n
        var kqn = (k + q) % n
        var arg = b[kn] + b[kpn] + b[(k - 1) % n]
        var a3: UInt32 = 1566083941 * (arg ^ (arg >> 27))
        var a4: UInt32 = a3 - UInt32(kn)
        b[kpn] ^= a3
        b[kqn] ^= a4
        b[kn] = a4
    return b^


# The file-scope engine and RANDOM_SEED's static seed_vals
struct _RandomState(Copyable, Movable):
    var random_generator: _minstd_rand0
    var seed_vals_init: Bool
    var seed_vals: List[Int32]

    def __init__(out self):
        self.random_generator = _minstd_rand0()
        self.seed_vals_init = False
        self.seed_vals = List[Int32]()


def _make_random_state() -> _RandomState:
    return _RandomState()


comptime _RANDOM_STATE = _Global["objexx_random_state", _make_random_state]


def _state() -> Pointer[_RandomState, MutUntrackedOrigin]:
    try:
        return _RANDOM_STATE.get_or_create_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
    except e:
        abort(String("objexx random: no global state: ", e))


def _time() -> Int32:
    # int( std::time( NULL ) )
    var t = external_call["time", Int64](Int64(0))
    return t.cast[DType.int32]()


# Random Number: uniform_real_distribution< double >( 0.0, 1.0 )( random_generator )
def RANDOM_NUMBER(mut harvest: Float64):
    var st = _state()
    # std::generate_canonical< double, 53 >: r = 2147483646, log2r = 30, m = 2 draws
    var r: Float64 = 2147483646.0
    var sum: Float64 = 0.0
    var tmp: Float64 = 1.0
    for _ in range(2):
        sum += Float64(st[].random_generator.next() - 1) * tmp
        # tmp *= r in long double, then rounded to double: 1 * r is exact, r * r rounds
        # 2^62 - 2^33 + 4 to 2^62 - 2^33
        tmp = r if tmp == 1.0 else 4611686009837453312.0
    var ret = sum / tmp
    if ret >= 1.0:
        ret = Float64(from_bits=UInt64(0x3FEFFFFFFFFFFFFF))  # std::nextafter( 1.0, 0.0 )
    harvest = (ret * (1.0 - 0.0)) + 0.0


# Random Seed Interface
def RANDOM_SEED(
    size: ObjexxFCL__Optional[Int32] = ObjexxFCL__Optional[Int32](),
    put: ObjexxFCL__Optional[Array1D[Int32]] = ObjexxFCL__Optional[Array1D[Int32]](),
    get: ObjexxFCL__Optional[Array1D[Int32]] = ObjexxFCL__Optional[Array1D[Int32]](),
):
    var st = _state()
    if not st[].seed_vals_init:  # static std::vector< int > seed_vals{ int( std::time( NULL ) ), int( std::time( NULL ) ) }
        st[].seed_vals = [_time(), _time()]
        st[].seed_vals_init = True
    if size.present():
        debug_assert((not put.present()) and (not get.present()))  # At most one arg allowed
        size.__assign__(Int32(len(st[].seed_vals)))
    elif put.present():
        debug_assert(not get.present())  # At most one arg allowed
        st[].seed_vals.clear()
        for i in range(Int(put().size())):
            st[].seed_vals.append(put()[linear=i])
        st[].random_generator.seed(st[].seed_vals)
    elif get.present():
        get().__assign__(Int32(0))  # In case it has more elements than seed_vals
        var e = min(len(st[].seed_vals), Int(get().size()))
        for i in range(e):
            get()[linear=i] = st[].seed_vals[i]
    else:  # No arguments
        st[].seed_vals = [_time(), _time()]
        st[].random_generator.seed(st[].seed_vals)

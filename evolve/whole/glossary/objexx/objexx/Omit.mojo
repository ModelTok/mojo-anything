# Omit: Omit Argument Class (ObjexxFCL/Omit.hh)
#
# C++ also defines `static constexpr Omit _{};`. `_` is the discard pattern in Mojo and
# cannot name a value, so every C++ use of `_` is written `Omit()`.


@fieldwise_init
struct Omit(ImplicitlyCopyable, Copyable, Defaultable, Movable):
    pass

# ProxySentinel: Array Proxy Sentinel (ObjexxFCL/ProxySentinel.hh, namespace internal)
#
# Only the protected proxy constructors of Array/Array1/Array2 take it, and no class in this
# ObjexxFCL variant calls them (see REPORT.md), so nothing uses it here.


@fieldwise_init
struct ProxySentinel(ImplicitlyCopyable, Copyable, Defaultable, Movable):
    pass

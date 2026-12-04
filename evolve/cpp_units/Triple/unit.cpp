template <typename T>
struct Triple {
    T a; T b; T c;
    Triple(T x, T y, T z) : a(x), b(y), c(z) {}
    T mid() const { T m = a; if (b < m) m = b; if (c < m) m = c; return m; }
};

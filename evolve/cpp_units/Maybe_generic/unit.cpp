template <typename T>
struct Maybe {
    bool present;
    T value;
    Maybe() : present(false), value(T(0)) {}
    Maybe(T v) : present(true), value(v) {}
    T get_or(T fallback) const { return present ? value : fallback; }
    bool has() const { return present; }
};

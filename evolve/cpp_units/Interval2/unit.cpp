struct Interval2 {
    double lo; double hi;
    Interval2(double a, double b) : lo(a), hi(b) {}
    Interval2 operator+(const Interval2& o) const { return Interval2(lo+o.lo, hi+o.hi); }
    Interval2 operator*(double s) const { return Interval2(lo*s, hi*s); }
    bool operator==(const Interval2& o) const { return lo==o.lo && hi==o.hi; }
    double width() const { return hi - lo; }
    bool contains(double x) const { return x >= lo && x <= hi; }
    bool overlaps(const Interval2& o) const { return lo <= o.hi && o.lo <= hi; }
};

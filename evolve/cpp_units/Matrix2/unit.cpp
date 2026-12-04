struct Mat2 {
    double a; double b; double c; double d;
    Mat2(double a_, double b_, double c_, double d_) : a(a_), b(b_), c(c_), d(d_) {}
    Mat2 operator+(const Mat2& o) const { return Mat2(a+o.a, b+o.b, c+o.c, d+o.d); }
    Mat2 operator*(const Mat2& o) const { return Mat2(a*o.a + b*o.c, a*o.b + b*o.d, c*o.a + d*o.c, c*o.b + d*o.d); }
    double det() const { return a*d - b*c; }
};

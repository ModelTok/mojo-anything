struct Calculator {
    double acc;
    Calculator() : acc(0.0) {}
    Calculator& add(double x) { acc += x; return *this; }
    Calculator& sub(double x) { acc -= x; return *this; }
    Calculator& mul(double x) { acc *= x; return *this; }
    Calculator& clear() { acc = 0.0; return *this; }
    double result() const { return acc; }
};

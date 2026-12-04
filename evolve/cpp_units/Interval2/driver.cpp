int main(){
    Interval2 a(1.0, 5.0);
    Interval2 b(3.0, 8.0);
    Interval2 s = a + b;
    printf("%.6g\n", s.lo); printf("%.6g\n", s.hi);
    Interval2 m = a * 2.0;
    printf("%.6g\n", m.lo); printf("%.6g\n", m.hi);
    printf("%.6g\n", a.width());
    printf("%d\n", (int)a.contains(3.0));
    printf("%d\n", (int)a.contains(7.0));
    printf("%d\n", (int)a.overlaps(b));
    printf("%d\n", (int)a.overlaps(Interval2(6.0, 9.0)));
    printf("%d\n", (int)(a == a));
    return 0;
}

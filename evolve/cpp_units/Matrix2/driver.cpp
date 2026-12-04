int main(){
    Mat2 m(1.0, 2.0, 3.0, 4.0);
    Mat2 i(1.0, 0.0, 0.0, 1.0);
    Mat2 p = m * i;
    printf("%.6g\n", p.a);
    printf("%.6g\n", p.d);
    Mat2 s = m + m;
    printf("%.6g\n", s.b);
    printf("%.6g\n", m.det());
    return 0;
}

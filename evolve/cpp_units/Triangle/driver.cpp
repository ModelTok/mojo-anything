int main(){
    { Triangle t(0.0, 0.0, 4.0, 0.0, 0.0, 3.0); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    { Triangle t(0.0, 0.0, 1.0, 0.0, 0.0, 1.0); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    { Triangle t(0.0, 0.0, 0.0, 3.0, 4.0, 0.0); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    { Triangle t(0.0, 0.0, 1.0, 1.0, 2.0, 2.0); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    { Triangle t(1.5, -2.25, 3.1, 4.7, -0.3, 0.9); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    { Triangle t(1000000.0, 2000000.0, -3000000.0, 450000.0, 7.25, -8.5); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    { Triangle t(0.1, 0.2, 0.3, 0.4, 0.5, 0.7); printf("%.17g\n%.17g\n", t.area(), t.perimeter()); }
    return 0;
}

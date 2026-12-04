int main(){
    Maybe<int> a(42);
    Maybe<int> b;
    printf("%d\n", a.has() ? 1 : 0);
    printf("%d\n", a.get_or(-1));
    printf("%d\n", b.has() ? 1 : 0);
    printf("%d\n", b.get_or(-1));
    Maybe<double> c(3.5);
    printf("%.6g\n", c.get_or(0.0));
    return 0;
}

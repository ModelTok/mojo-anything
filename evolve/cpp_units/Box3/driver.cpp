int main(){
    Box3 b(0.0, 0.0, 0.0, 2.0, 3.0, 4.0);
    printf("%.10g\n", b.volume());
    printf("%d\n", b.contains(1.0, 1.0, 1.0) ? 1 : 0);
    printf("%d\n", b.contains(5.0, 1.0, 1.0) ? 1 : 0);
    return 0;
}

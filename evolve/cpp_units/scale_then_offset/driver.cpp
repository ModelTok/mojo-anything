int main(){
    auto f = scale_then_offset(2.0, 1.5);
    printf("%.6f\n", f(3.0));
    printf("%.6f\n", f(0.0));
    return 0;
}

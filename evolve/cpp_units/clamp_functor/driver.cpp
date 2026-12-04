int main(){
    auto c = make_clamp(0, 10);
    printf("%d\n", c(-5));
    printf("%d\n", c(7));
    printf("%d\n", c(15));
    return 0;
}

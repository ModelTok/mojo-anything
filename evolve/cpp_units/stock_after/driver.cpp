int main(){
    printf("%d\n", stock_after({"nut","bolt"}, {1, 0}, {"nut","nut","bolt","gear"}));
    printf("%d\n", stock_after({}, {}, {"x"}));
    printf("%d\n", stock_after({"a"}, {3}, {"a","a"}));
    printf("%d\n", stock_after({"a","b"}, {0, 2}, {}));
    return 0;
}

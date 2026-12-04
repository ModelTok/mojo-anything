int main(){
    printf("%d\n", lookup_grows({"a","b","a"}, {"a"}));
    printf("%d\n", lookup_grows({"a","b","a"}, {"z","y","a"}));
    printf("%d\n", lookup_grows({}, {"x","x"}));
    printf("%d\n", lookup_grows({"q"}, {}));
    return 0;
}

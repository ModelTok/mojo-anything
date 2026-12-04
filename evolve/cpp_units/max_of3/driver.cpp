int main(){
    printf("%d\n", max_of3<int>(4, 9, -2));
    printf("%d\n", max_of3<int>(-4, -9, -2));
    printf("%.17g\n", max_of3<double>(0.25, -1.0, 0.125));
    printf("%s\n", max_of3<std::string>("pear", "apple", "zoo").c_str());
    printf("%s\n", max_of3<std::string>("b", "B", "ab").c_str());
    return 0;
}

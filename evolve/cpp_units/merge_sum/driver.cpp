int main(){
    std::vector<std::string> k1 = {"x","y"};
    std::vector<int> v1 = {10, 20};
    std::vector<std::string> k2 = {"y","z"};
    std::vector<int> v2 = {5, 7};
    printf("%d\n", merge_sum(k1, v1, k2, v2, "x"));
    printf("%d\n", merge_sum(k1, v1, k2, v2, "y"));
    printf("%d\n", merge_sum(k1, v1, k2, v2, "z"));
    printf("%d\n", merge_sum(k1, v1, k2, v2, "w"));
    std::vector<std::string> k3 = {"a","a","b","a"};
    std::vector<int> v3 = {1, -4, 9, 100};
    std::vector<std::string> k4 = {"b","","a"};
    std::vector<int> v4 = {-9, 3, -50};
    std::vector<std::string> e;
    std::vector<int> ev;
    printf("%d\n", merge_sum(k3, v3, k4, v4, "a"));
    printf("%d\n", merge_sum(k3, v3, k4, v4, "b"));
    printf("%d\n", merge_sum(k3, v3, k4, v4, ""));
    printf("%d\n", merge_sum(k3, v3, e, ev, "a"));
    printf("%d\n", merge_sum(e, ev, k4, v4, "b"));
    printf("%d\n", merge_sum(e, ev, e, ev, "a"));
    std::vector<std::string> k5 = {"\xc3\xa9t\xc3\xa9","A","a"};
    std::vector<int> v5 = {1000000000, 1, 2};
    printf("%d\n", merge_sum(k5, v5, k5, v5, "A"));
    printf("%d\n", merge_sum(k5, v5, k5, v5, "\xc3\xa9t\xc3\xa9"));
    return 0;
}

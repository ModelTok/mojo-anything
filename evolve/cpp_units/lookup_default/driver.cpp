int main(){
    std::map<std::string,int> ages;
    ages["alice"] = 30;
    ages["bob"] = 25;
    printf("%d\n", lookup_default(ages, "alice", -1));
    printf("%d\n", lookup_default(ages, "bob", -1));
    printf("%d\n", lookup_default(ages, "carol", -1));
    return 0;
}

int main(){
    auto d = [](int n){ return n * 2; };
    running_apply(d, 1, 5);
    return 0;
}

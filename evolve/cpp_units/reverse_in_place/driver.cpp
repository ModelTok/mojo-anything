int main(){
    std::vector<double> c = {10.0,20.0,30.0,40.0,50.0};
    reverse_in_place(c);
    for (size_t i = 0; i < c.size(); ++i) printf("%.6g\n", c[i]);
    return 0;
}

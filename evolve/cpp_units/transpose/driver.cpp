int main(){
    std::vector<std::vector<double>> m = {{1.0,2.0,3.0},{4.0,5.0,6.0}};
    std::vector<std::vector<double>> t = transpose(m);
    for (size_t i = 0; i < t.size(); ++i)
        for (size_t j = 0; j < t[i].size(); ++j)
            printf("%.6g\n", t[i][j]);
    return 0;
}

int main(){
    std::vector<std::vector<double>> m = identity_build(3);
    for (size_t i = 0; i < m.size(); ++i)
        for (size_t j = 0; j < m[i].size(); ++j)
            printf("%.6g\n", m[i][j]);
    return 0;
}

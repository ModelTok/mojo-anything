int main(){
    std::vector<std::vector<double>> m={{2.0,0.0,1.0},{3.0,0.0,0.0},{5.0,1.0,1.0}};
    printf("%.6g\n", det3x3(m));
    std::vector<std::vector<double>> id={{1.0,0.0,0.0},{0.0,1.0,0.0},{0.0,0.0,1.0}};
    printf("%.6g\n", det3x3(id));
    return 0;
}

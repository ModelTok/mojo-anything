int main(){
    Calculator c;
    c.add(10.0).sub(3.0).mul(2.0);
    printf("%.6g\n", c.result());
    c.clear();
    c.add(5.0).mul(5.0);
    printf("%.6g\n", c.result());
    c.sub(1.0);
    printf("%.6g\n", c.result());
    return 0;
}

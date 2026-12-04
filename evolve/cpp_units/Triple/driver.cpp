int main(){
    { Triple<int> t(5, 2, 8); printf("%d\n", t.mid()); }
    { Triple<int> t(-1, -1, -7); printf("%d\n", t.mid()); }
    { Triple<int> t(3, 3, 3); printf("%d\n", t.mid()); }
    { Triple<double> u(3.5, 9.0, 1.5); printf("%.17g\n", u.mid()); }
    { double a = 0.1, b = 0.2; Triple<double> u(a, a + b, -0.5); printf("%.17g\n", u.mid()); }
    { Triple<std::string> s("pear", "apple", "fig"); printf("%s\n", s.mid().c_str()); }
    { Triple<std::string> s("b", "B", "ba"); printf("%s\n", s.mid().c_str()); }
    { Triple<std::string> s("", "z", "a"); printf("[%s]\n", s.mid().c_str()); }
    return 0;
}

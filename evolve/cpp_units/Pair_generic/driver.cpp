int main(){
    { Pair<int> p(3, 1); printf("%d\n%d\n", p.smaller(), p.swapped().first); }
    { Pair<double> p(-0.5, 2.5); printf("%.17g\n%.17g\n", p.smaller(), p.swapped().second); }
    { Pair<std::string> p("b", "a"); printf("%s\n%s\n", p.smaller().c_str(), p.swapped().first.c_str()); }
    return 0;
}

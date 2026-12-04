long parse_positive(long n){
    if (n <= 0) throw std::runtime_error("must be positive");
    long total = 0;
    for (long i = 1; i <= n; ++i) total += i;
    return total;
}
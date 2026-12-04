long range_sum(const std::vector<long>& v, long lo, long hi){
    long s = 0;
    for(long i=lo;i<=hi;i++) s += v[i];
    return s;
}

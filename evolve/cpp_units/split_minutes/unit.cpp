long split_minutes(long total){
    long h = total / 60;
    long m = total % 60;
    return h * 1000 + m;
}

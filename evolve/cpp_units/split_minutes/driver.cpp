int main(){
    long xs[] = {125, 60, 59, 0, -1, -59, -60, -61, -125, 7201};
    for (long x : xs) printf("%ld\n", split_minutes(x));
    return 0;
}

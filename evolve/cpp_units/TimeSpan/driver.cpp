void show(const TimeSpan& t){ printf("%ld\n%ld\n%ld\n%ld\n", t.secs, t.hours(), t.minutes(), t.seconds()); }
int main(){
    TimeSpan a(1, 30, 0);
    TimeSpan b(0, 45, 30);
    show(a + b);
    show(a - b);
    show(b - a);
    show(b * 2);
    show(a * -3);
    show(TimeSpan(0, -1, 5));
    show(TimeSpan(-2, 0, 0) + TimeSpan(0, 0, 1));
    printf("%d\n", (int)(b < a));
    printf("%d\n", (int)(a < b));
    printf("%d\n", (int)(a == a));
    printf("%d\n", (int)(a == b));
    printf("%d\n", (int)(TimeSpan(0, 90, 0) == a));
    return 0;
}

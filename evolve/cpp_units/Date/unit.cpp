struct Date { int year; int month; int day; };
bool is_leap(int y) {
    return (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0);
}
int day_of_year(Date d) {
    int days[12] = {31,28,31,30,31,30,31,31,30,31,30,31};
    int total = d.day;
    for (int i = 0; i < d.month - 1; ++i) total += days[i];
    if (d.month > 2 && is_leap(d.year)) total += 1;
    return total;
}

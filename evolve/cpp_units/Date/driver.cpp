int main(){
    Date d{2020, 3, 1};
    printf("%d\n", day_of_year(d));
    printf("%d\n", is_leap(2020) ? 1 : 0);
    printf("%d\n", is_leap(2021) ? 1 : 0);
    Date e{2021, 12, 31};
    printf("%d\n", day_of_year(e));
    return 0;
}

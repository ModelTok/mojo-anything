from unit import Date, is_leap, day_of_year


def main():
    var d = Date(2020, 3, 1)
    print(day_of_year(d))
    print(Int(is_leap(2020)))
    print(Int(is_leap(2021)))
    var e = Date(2021, 12, 31)
    print(day_of_year(e))

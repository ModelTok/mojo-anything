@fieldwise_init
struct Date(Copyable, Movable):
    var year: Int
    var month: Int
    var day: Int


def is_leap(y: Int) -> Bool:
    return (y % 4 == 0 and y % 100 != 0) or (y % 400 == 0)


def day_of_year(d: Date) -> Int:
    var days: List[Int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    var total = d.day
    for i in range(d.month - 1):
        total += days[i]
    if d.month > 2 and is_leap(d.year):
        total += 1
    return total

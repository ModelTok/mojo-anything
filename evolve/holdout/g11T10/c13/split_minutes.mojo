def split_minutes(total: Int) -> Int:
    var h = total // 60
    var m = total - h * 60
    if m != 0 and total < 0:
        h += 1
        m -= 60
    return h * 1000 + m

def split_minutes(total: Int) -> Int:
    var h = total // 60
    var m = total % 60
    if (total < 0) and (m != 0):
        h += 1
        m += 60
    return h * 1000 + m

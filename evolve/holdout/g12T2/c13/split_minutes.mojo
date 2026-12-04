def split_minutes(total: Int) -> Int:
    var h = total // 60
    var m = total % 60
    if m < 0:
        m += 60
        h -= 1
    return h * 1000 + m

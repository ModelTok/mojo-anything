def split_minutes(total: Int) -> Int:
    var h = total // 60
    var m = total % 60
    return h * 1000 + m

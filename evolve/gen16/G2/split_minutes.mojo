def split_minutes(total: Int) -> Int:
    var h: Int = total // 60
    var m: Int = total % 60
    return h * 1000 + m

def split_minutes(total: Int) -> Int:
    var h = total // 60
    if total % 60 != 0 and ((total < 0) != (60 < 0)):
        h += 1
    var m = total - h * 60
    return h * 1000 + m

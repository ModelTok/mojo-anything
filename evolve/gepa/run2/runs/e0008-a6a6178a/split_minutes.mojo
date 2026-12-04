def split_minutes(total: Int) -> Int:
    var q = total // 60
    if total % 60 != 0 and ((total < 0) != (60 < 0)):
        q += 1
    var h = q
    var m = total - h * 60
    return h * 1000 + m

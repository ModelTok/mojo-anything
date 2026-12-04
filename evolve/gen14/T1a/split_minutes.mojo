def split_minutes(total: Int) -> Int:
    var h = total // 60
    if total < 0 and total % 60 != 0:
        h += 1
    return h * 1000 + (total - h * 60)

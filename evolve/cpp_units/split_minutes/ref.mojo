def split_minutes(total: Int) -> Int:
    var h = total // 60
    if h < 0 and h * 60 != total:
        h += 1
    return h * 1000 + (total - h * 60)

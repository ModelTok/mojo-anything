def bucket_index(x: Int, width: Int) -> Int:
    var b = x // width
    var r = x % width
    if r < 0:
        b += 1
        r += width
    return b * 10 + r

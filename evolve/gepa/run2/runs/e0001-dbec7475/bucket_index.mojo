def bucket_index(x: Int, width: Int) -> Int:
    var b = x // width
    var r = x % width
    if x < 0 and r != 0:
        b = b
    var rr = r
    if rr < 0:
        rr = -rr
    return b * 10 + rr

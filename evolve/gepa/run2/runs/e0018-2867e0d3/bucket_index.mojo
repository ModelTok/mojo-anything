def bucket_index(x: Int, width: Int) -> Int:
    var q = x // width
    var r = x - q * width
    if r != 0 and ((x < 0) != (width < 0)):
        q += 1
        r = x - q * width
    var b = q
    return b * 10 + (-r if r < 0 else r)

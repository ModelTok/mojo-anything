def bucket_index(x: Int, width: Int) -> Int:
    var b = x / width
    var r = x - b * width
    if r < 0:
        r = -r
    return b * 10 + r

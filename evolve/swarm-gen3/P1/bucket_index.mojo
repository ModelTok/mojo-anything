def bucket_index(x: Int, width: Int) -> Int:
    var b = x // width
    var r = x % width
    if r != 0 and ((x < 0) != (width < 0)):
        b += 1
    r = x - b * width
    var ar = r
    if r < 0:
        ar = -r
    return b * 10 + ar

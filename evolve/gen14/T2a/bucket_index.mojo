def bucket_index(x: Int, width: Int) -> Int:
    var b = x // width
    if x % width != 0 and ((x < 0) != (width < 0)):
        b += 1
    var r = x - b * width
    return b * 10 + (r if r >= 0 else -r)

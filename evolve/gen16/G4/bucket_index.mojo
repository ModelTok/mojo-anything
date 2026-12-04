def bucket_index(x: Int, width: Int) -> Int:
    var b = x / width
    var r = x % width
    var val = -r if r < 0 else r
    return b * 10 + val

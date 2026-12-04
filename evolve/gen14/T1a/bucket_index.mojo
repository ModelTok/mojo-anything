def bucket_index(x: Int, width: Int) -> Int:
    var b = x / width
    var r = x - b * width
    return b * 10 + (r if r >= 0 else -r)

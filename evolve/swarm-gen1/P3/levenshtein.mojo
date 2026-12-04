def levenshtein(a: String, b: String) -> Int:
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int]()
    var cur = List[Int]()
    for i in range(m + 1):
        prev.append(i)
        cur.append(0)
    for i in range(1,

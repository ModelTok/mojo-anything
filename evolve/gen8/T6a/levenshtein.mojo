def levenshtein(a: String, b: String) -> Int:
    var x = a.as_bytes()
    var y = b.as_bytes()
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int]()
    var cur = List[Int]()
    for j in range(m + 1):
        prev.append(j)
        cur.append(0)
    for i in range(1, n + 1):
        cur[0] = i
        for j in range(1, m + 1):
            var cost = 0 if x[i - 1] == y[j - 1] else 1
            cur[j] = min(prev[j] + 1, min(cur[j - 1] + 1, prev[j - 1] + cost))
        for j in range(m + 1):
            prev[j] = cur[j]
    return prev[m]

def levenshtein(a: String, b: String) -> Int:
    var ab = a.as_bytes()
    var bb = b.as_bytes()
    var n = len(ab)
    var m = len(bb)
    var prev = List[Int]()
    var cur = List[Int]()
    for j in range(m + 1):
        prev.append(j)
        cur.append(0)
    for i in range(1, n + 1):
        cur[0] = i
        for j in range(1, m + 1):
            var cost = 0 if ab[i - 1] == bb[j - 1] else 1
            cur[j] = min(min(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + cost)
        prev = cur.copy()
    return prev[m]

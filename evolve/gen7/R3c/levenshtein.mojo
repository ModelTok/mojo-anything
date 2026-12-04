def levenshtein(a: String, b: String) -> Int:
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int](capacity=m + 1)
    var cur = List[Int](capacity=m + 1)
    for j in range(m + 1):
        prev.append(j)
        cur.append(0)
    var ab = a.as_bytes()
    var bb = b.as_bytes()
    for i in range(1, n + 1):
        cur[0] = i
        for j in range(1, m + 1):
            var cost = 0 if ab[i - 1] == bb[j - 1] else 1
            var d = prev[j] + 1
            var ins = cur[j - 1] + 1
            var sub = prev[j - 1] + cost
            var mn = d
            if ins < mn:
                mn = ins
            if sub < mn:
                mn = sub
            cur[j] = mn
        for j in range(m + 1):
            prev[j] = cur[j]
    return prev[m]

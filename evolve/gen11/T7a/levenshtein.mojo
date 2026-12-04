def levenshtein(a: String, b: String) -> Int:
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int]()
    for j in range(m + 1):
        prev.append(j)
    for i in range(1, n + 1):
        var cur = List[Int]()
        cur.append(i)
        for j in range(1, m + 1):
            var cost = 0
            if a.as_bytes()[i - 1] != b.as_bytes()[j - 1]:
                cost = 1
            var mn = prev[j] + 1
            var ins = cur[j - 1] + 1
            var sub = prev[j - 1] + cost
            if ins < mn:
                mn = ins
            if sub < mn:
                mn = sub
            cur.append(mn)
        prev = cur.copy()
    return prev[m]

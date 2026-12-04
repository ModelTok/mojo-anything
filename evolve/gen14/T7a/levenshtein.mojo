def levenshtein(a: String, b: String) -> Int:
    var ab = a.as_bytes()
    var bb = b.as_bytes()
    var n = len(ab)
    var m = len(bb)
    var prev = List[Int](length=m + 1, fill=0)
    var cur = List[Int](length=m + 1, fill=0)
    for j in range(m + 1):
        prev[j] = j
    for i in range(1, n + 1):
        cur[0] = i
        for j in range(1, m + 1):
            var cost = 1
            if ab[i - 1] == bb[j - 1]:
                cost = 0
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

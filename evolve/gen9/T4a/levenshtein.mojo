def levenshtein(a: String, b: String) -> Int:
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int](length=m + 1, fill=0)
    var cur = List[Int](length=m + 1, fill=0)
    for j in range(m + 1):
        prev[j] = j
    for i in range(1, n + 1):
        cur[0] = i
        for j in range(1, m + 1):
            var cost = 0 if a.as_bytes()[i - 1] == b.as_bytes()[j - 1] else 1
            var mn = prev[j] + 1
            if cur[j - 1] + 1 < mn:
                mn = cur[j - 1] + 1
            if prev[j - 1] + cost < mn:
                mn = prev[j - 1] + cost
            cur[j] = mn
        for j in range(m + 1):
            prev[j] = cur[j]
    return prev[m]

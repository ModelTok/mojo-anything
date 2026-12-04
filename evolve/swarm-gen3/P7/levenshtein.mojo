def levenshtein(a: String, b: String) -> Int:
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int]()
    var cur = List[Int]()
    for j in range(m + 1):
        prev.append(j)
    for j in range(m + 1):
        cur.append(0)
    for i in range(1, n + 1):
        cur[0] = i
        for j in range(1, m + 1):
            var cost = 0
            if a[byte=i - 1] == b[byte=j - 1]:
                cost = 0
            else:
                cost = 1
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

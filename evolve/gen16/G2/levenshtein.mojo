def levenshtein(a: String, b: String) -> Int:
    var n = a.byte_length()
    var m = b.byte_length()
    var prev = List[Int]()
    var cur = List[Int]()
    for j in 0..=m:
        prev.append(j)
    for j in 0..=m:
        cur.append(0)
    for i in 1..=n:
        cur[0] = i
        for j in 1..=m:
            var cost = 0
            if a.as_bytes()[i-1] != b.as_bytes()[j-1]:
                cost = 1
            var d = prev[j] + 1
            var ins = cur[j-1] + 1
            var sub = prev[j-1] + cost
            var mn = d
            if ins < mn:
                mn = ins
            if sub < mn:
                mn = sub
            cur[j] = mn
        for j in 0..=m:
            prev[j] = cur[j]
    return prev[m]

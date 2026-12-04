def lookup_grows(words: List[String], queries: List[String]) raises -> Int:
    var m = Dict[String, Int]()
    for w in words:
        m[w] = m.get(w, 0) + 1
    var total = 0
    for q in queries:
        var v = m.get(q, 0)
        m[q] = v
        total += v * 100
    return total + len(m)

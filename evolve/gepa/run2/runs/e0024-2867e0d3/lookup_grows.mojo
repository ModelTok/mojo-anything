from std.collections import Dict

def lookup_grows(words: List[String], queries: List[String]) raises -> Int:
    var m = Dict[String, Int]()
    for w in words:
        m[w] = m.get(w, 0) + 1
    var total = 0
    for q in queries:
        if q not in m:
            m[q] = 0
        total += m[q] * 100
    return total + len(m)

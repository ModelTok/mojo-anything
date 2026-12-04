def min_value_key(keys: List[Int], vals: List[Int]) raises -> Int:
    var m = Dict[Int, Int]()
    for i in range(len(keys)):
        m[keys[i]] = vals[i]
    var best_key = keys[0]
    if keys[0] not in m:
        m[keys[0]] = 0
    var best_val = m[keys[0]]
    for i in range(len(keys)):
        if keys[i] not in m:
            m[keys[i]] = 0
        if m[keys[i]] < best_val:
            best_val = m[keys[i]]
            best_key = keys[i]
    return best_key

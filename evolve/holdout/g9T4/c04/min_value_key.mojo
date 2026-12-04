def min_value_key(keys: List[Int], vals: List[Int]) raises -> Int:
    var m = Dict[Int, Int]()
    for i in range(len(keys)):
        m[keys[i]] = vals[i]
    var best_key = keys[0]
    var best_val = m[keys[0]]
    for i in range(len(keys)):
        if m[keys[i]] < best_val:
            best_val = m[keys[i]]
            best_key = keys[i]
    return best_key

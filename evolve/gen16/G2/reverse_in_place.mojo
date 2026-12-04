def reverse_in_place(mut v: List[Float64]):
    var i: Int = 0
    var j: Int = v.len() - 1
    while i < j:
        var tmp: Float64 = v[i]
        v[i] = v[j]
        v[j] = tmp
        i += 1
        j -= 1

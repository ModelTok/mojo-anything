def reverse_in_place(mut v: List[Float64]):
    var i = 0
    var j = v.byte_length() - 1
    while i < j:
        var tmp = v[i]
        v[i] = v[j]
        v[j] = tmp
        i += 1
        j -= 1

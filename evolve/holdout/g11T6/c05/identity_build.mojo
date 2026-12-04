def identity_build(n: Int) -> List[List[Float64]]:
    var m = List[List[Float64]]()
    for _ in range(n):
        var row = List[Float64]()
        for _ in range(n):
            row.append(0.0)
        m.append(row^)
    for i in range(n):
        m[i][i] = 1.0
    return m^

def identity_build(n: Int) -> List[List[Float64]]:
    var m = List[List[Float64]]()
    for i in range(n):
        var row = List[Float64]()
        for j in range(n):
            row.append(1.0 if i == j else 0.0)
        m.append(row^)
    return m^

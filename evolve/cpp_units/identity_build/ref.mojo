def identity_build(n: Int) -> List[List[Float64]]:
    var m = List[List[Float64]]()
    for i in range(n):
        var row = List[Float64]()
        for j in range(n):
            if i == j:
                row.append(1.0)
            else:
                row.append(0.0)
        m.append(row^)
    return m^

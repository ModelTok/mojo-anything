def transpose(m: List[List[Float64]]) -> List[List[Float64]]:
    var rows = len(m)
    var cols = len(m[0])
    var t = List[List[Float64]]()
    for _ in range(cols):
        var row = List[Float64]()
        for _ in range(rows):
            row.append(0.0)
        t.append(row^)
    for i in range(rows):
        for j in range(cols):
            t[j][i] = m[i][j]
    return t^

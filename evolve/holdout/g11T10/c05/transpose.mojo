def transpose(m: List[List[Float64]]) -> List[List[Float64]]:
    var rows = len(m)
    var cols = len(m[0])
    var t = List[List[Float64]]()
    for j in range(cols):
        var row = List[Float64](length=rows, fill=0.0)
        for i in range(rows):
            row[i] = m[i][j]
        t.append(row^)
    return t^

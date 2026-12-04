def transpose(m: List[List[Float64]]) -> List[List[Float64]]:
    var rows = len(m)
    var cols = len(m[0])
    var t = List[List[Float64]]()
    for _ in range(cols):
        t.append(List[Float64](length=rows, fill=0.0))
    for i in range(rows):
        for j in range(cols):
            t[j][i] = m[i][j]
    return t^

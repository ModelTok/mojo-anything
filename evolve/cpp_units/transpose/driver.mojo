from unit import transpose


def main():
    var m: List[List[Float64]] = [[1.0, 2.0, 3.0], [4.0, 5.0, 6.0]]
    var t = transpose(m)
    for i in range(len(t)):
        for j in range(len(t[i])):
            print(t[i][j])

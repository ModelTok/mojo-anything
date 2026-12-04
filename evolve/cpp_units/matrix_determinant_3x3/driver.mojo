from unit import det3x3


def main():
    var m: List[List[Float64]] = [[2.0, 0.0, 1.0], [3.0, 0.0, 0.0], [5.0, 1.0, 1.0]]
    print(det3x3(m))
    var id: List[List[Float64]] = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
    print(det3x3(id))

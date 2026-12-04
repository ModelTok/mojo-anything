from unit import binary_search


def main():
    var data: List[Int] = [1, 3, 5, 7, 9, 11, 13]
    print(binary_search(data, 7))
    print(binary_search(data, 1))
    print(binary_search(data, 13))
    print(binary_search(data, 8))

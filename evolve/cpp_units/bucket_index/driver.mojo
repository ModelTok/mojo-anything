from unit import bucket_index


def main():
    var xs: List[Int] = [7, -7, 10, -10, -11, 0, 23, -23]
    for x in xs:
        print(bucket_index(x, 5))
    print(bucket_index(-7, -2))
    print(bucket_index(7, -2))

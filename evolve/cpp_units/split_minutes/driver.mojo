from unit import split_minutes


def main():
    var xs: List[Int] = [125, 60, 59, 0, -1, -59, -60, -61, -125, 7201]
    for x in xs:
        print(split_minutes(x))

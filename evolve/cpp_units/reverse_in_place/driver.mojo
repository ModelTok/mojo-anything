from unit import reverse_in_place


def main():
    var c: List[Float64] = [10.0, 20.0, 30.0, 40.0, 50.0]
    reverse_in_place(c)
    for i in range(len(c)):
        print(c[i])

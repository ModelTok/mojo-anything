from unit import bump_counter


def main():
    var c = 0
    bump_counter(c, 5)
    bump_counter(c, 3)
    print(c)

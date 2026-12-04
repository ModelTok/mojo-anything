from unit import lookup_grows


def main() raises:
    print(lookup_grows(["a", "b", "a"], ["a"]))
    print(lookup_grows(["a", "b", "a"], ["z", "y", "a"]))
    print(lookup_grows(List[String](), ["x", "x"]))
    print(lookup_grows(["q"], List[String]()))

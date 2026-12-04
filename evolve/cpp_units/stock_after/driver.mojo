from unit import stock_after


def main() raises:
    print(stock_after(["nut", "bolt"], [1, 0], ["nut", "nut", "bolt", "gear"]))
    print(stock_after(List[String](), List[Int](), ["x"]))
    print(stock_after(["a"], [3], ["a", "a"]))
    print(stock_after(["a", "b"], [0, 2], List[String]()))

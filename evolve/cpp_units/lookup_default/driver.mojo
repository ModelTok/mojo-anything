from unit import lookup_default


def main() raises:
    var ages = Dict[String, Int]()
    ages["alice"] = 30
    ages["bob"] = 25
    print(lookup_default(ages, "alice", -1))
    print(lookup_default(ages, "bob", -1))
    print(lookup_default(ages, "carol", -1))

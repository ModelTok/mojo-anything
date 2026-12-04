def parse_bool_checked(s: String) raises -> Int:
    if s == "true":
        return 1
    if s == "false":
        return 0
    raise Error("not a bool")

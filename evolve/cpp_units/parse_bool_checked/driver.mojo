from unit import parse_bool_checked


def main():
    try:
        print(parse_bool_checked("true"))
    except:
        print("bad")
    try:
        print(parse_bool_checked("false"))
    except:
        print("bad")
    try:
        print(parse_bool_checked("maybe"))
    except:
        print("bad")

from unit import parse_positive


def main():
    try:
        print(parse_positive(5))
    except:
        print("invalid")
    try:
        print(parse_positive(100))
    except:
        print("invalid")
    try:
        print(parse_positive(-3))
    except:
        print("invalid")
    try:
        print(parse_positive(0))
    except:
        print("invalid")
    try:
        print(parse_positive(1))
    except:
        print("invalid")
    try:
        print(parse_positive(2))
    except:
        print("invalid")
    try:
        print(parse_positive(1000000))
    except:
        print("invalid")
    try:
        print(parse_positive(-1))
    except:
        print("invalid")
    try:
        print(parse_positive(3000000))
    except:
        print("invalid")

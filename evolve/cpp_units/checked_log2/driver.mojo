from unit import checked_log2


def main():
    try:
        print(checked_log2(8.0))
    except:
        print("err")
    try:
        print(checked_log2(1.0))
    except:
        print("err")
    try:
        print(checked_log2(0.0))
    except:
        print("err")
    try:
        print(checked_log2(-2.0))
    except:
        print("err")

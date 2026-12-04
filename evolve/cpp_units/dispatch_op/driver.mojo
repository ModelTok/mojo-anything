from unit import dispatch_op


def main():
    print(dispatch_op(0, 6, 4))
    print(dispatch_op(1, 6, 4))
    print(dispatch_op(2, 6, 4))
    print(dispatch_op(3, 12, 4))
    print(dispatch_op(3, 5, 0))
    print(dispatch_op(9, 1, 1))

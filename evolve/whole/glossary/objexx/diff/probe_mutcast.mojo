def f[T: Copyable](ref val: T) -> Pointer[T, MutUntrackedOrigin]:
    return Pointer(to=val).unsafe_mut_cast[True]().unsafe_origin_cast[MutUntrackedOrigin]()


def main():
    var x = 3
    var p = f(x)
    p[] = 5
    print(x)

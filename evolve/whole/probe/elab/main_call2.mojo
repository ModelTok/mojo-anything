from std.sys import argv
from pk2 import *


def _e_total() raises:
    var h = Holder()
    _ = total(h)


def _e_count() raises:
    var h = Holder()
    _ = h.count()


def main() raises:
    if len(argv()) > 1000:  # never at run time; the calls make the compiler instantiate every body
        _e_total()
        _e_count()

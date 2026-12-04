# Index: Index Class (ObjexxFCL/Index.hh)

from .Omit import Omit


struct Index(ImplicitlyCopyable, Copyable, Defaultable, Movable, Intable, Equatable):
    var init_: Bool  # Index initialized?
    var i_: Int  # Index

    # Default Constructor
    def __init__(out self):
        self.init_ = False
        self.i_ = 0

    # Index Constructor
    @implicit
    def __init__(out self, i: Int):
        self.init_ = True
        self.i_ = i

    # Omit Constructor
    @implicit
    def __init__(out self, o: Omit):
        self.init_ = False
        self.i_ = 0

    # Scalar Assignment: operator =( int )
    def __assign__(mut self, i: Int):
        self.init_ = True
        self.i_ = i

    # int Conversion: operator int()
    def __int__(self) -> Int:
        debug_assert(self.init_)
        return self.i_

    # Initialized?
    def initialized(self) -> Bool:
        return self.init_

    # Index
    def i(self) -> Int:
        debug_assert(self.init_)
        return self.i_

    # Clear
    def clear(mut self):
        self.init_ = False
        self.i_ = 0

    # Index Set
    def i(mut self, i: Int) -> ref[self] Self:
        self.init_ = True
        self.i_ = i
        return self

    # Swap
    def swap(mut self, mut I: Index):
        var t_init = self.init_
        var t_i = self.i_
        self.init_ = I.init_
        self.i_ = I.i_
        I.init_ = t_init
        I.i_ = t_i

    # Index == Index
    def __eq__(self, b: Index) -> Bool:
        return (self.i() == b.i()) if (self.initialized() and b.initialized()) else not (
            self.initialized() or b.initialized()
        )

    # Index != Index
    def __ne__(self, b: Index) -> Bool:
        return not (self == b)

    # Index == int
    def __eq__(self, b: Int) -> Bool:
        return self.initialized() and (self.i() == b)

    # Index != int
    def __ne__(self, b: Int) -> Bool:
        return not (self == b)


# Swap (swap is a Mojo built-in: trailing underscore)
def swap_(mut a: Index, mut b: Index):
    a.swap(b)

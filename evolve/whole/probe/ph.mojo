struct EPVector[T0: AnyType](Copyable, Movable):
    def __init__(out self):
        pass


struct EPVectorB[T0: Copyable](Copyable, Movable):
    def __init__(out self):
        pass


struct Rec(Copyable, Movable):
    var x: Float64

    def __init__(out self):
        self.x = 0.0


struct User(Copyable, Movable):
    var a: EPVector[Rec]
    var b: EPVectorB[Rec]

    def __init__(out self):
        self.a = EPVector[Rec]()
        self.b = EPVectorB[Rec]()


def main():
    var u = User()
    _ = u^

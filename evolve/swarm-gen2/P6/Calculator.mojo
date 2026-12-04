struct Calculator(Copyable, Movable):
    var acc: Float64

    def __init__(out self):
        self.acc = 0.0

    def add(mut self, x: Float64) -> Self:
        self.acc += x
        return self^

    def sub(mut self, x: Float64) -> Self:
        self.acc -= x
        return self^

    def mul(mut self, x: Float64) -> Self:
        self.acc *= x
        return self^

    def clear(mut self) -> Self:
        self.acc = 0.0
        return self^

    def result(self) -> Float64:
        return self.acc

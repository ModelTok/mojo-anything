@fieldwise_init
struct Calculator(Copyable, Movable):
    var acc: Float64

    def __init__(out self):
        self.acc = 0.0

    def add(mut self, x: Float64):
        self.acc += x

    def sub(mut self, x: Float64):
        self.acc -= x

    def mul(mut self, x: Float64):
        self.acc *= x

    def clear(mut self):
        self.acc = 0.0

    def result(self) -> Float64:
        return self.acc

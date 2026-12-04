from std.math import log2
struct Thermostat(Copyable, Movable):
    var setpoint: Float64
    var current: Float64
    def __init__(out self, sp: Float64):
        self.setpoint = sp
        self.current = sp
    def adjust(mut self, delta: Float64):
        self.setpoint = self.setpoint + delta
    def step(mut self):
        self.current = self.current + (self.setpoint - self.current) * 0.5
    def error(self) -> Float64:
        var e = self.setpoint - self.current
        if e < 0:
            e = -e
        return e

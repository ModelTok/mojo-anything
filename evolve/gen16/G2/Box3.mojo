@fieldwise_init
struct Box3(Copyable, Movable):
    var lx: Float64
    var ly: Float64
    var lz: Float64
    var ux: Float64
    var uy: Float64
    var uz: Float64

    def __init__(out self, lx: Float64, ly: Float64, lz: Float64, ux: Float64, uy: Float64, uz: Float64):
        self.lx = lx
        self.ly = ly
        self.lz = lz
        self.ux = ux
        self.uy = uy
        self.uz = uz

    def volume(self) -> Float64:
        return (self.ux - self.lx) * (self.uy - self.ly) * (self.uz - self.lz)

    def contains(self, x: Float64, y: Float64, z: Float64) -> Bool:
        return x >= self.lx and x <= self.ux and y >= self.ly and y <= self.uy and z >= self.lz and z <= self.uz

struct Box3(Copyable, Movable):
    var lx: Float64
    var ly: Float64
    var lz: Float64
    var ux: Float64
    var uy: Float64
    var uz: Float64

    def __init__(out self, lx_: Float64, ly_: Float64, lz_: Float64, ux_: Float64, uy_: Float64, uz_: Float64):
        self.lx = lx_
        self.ly = ly_
        self.lz = lz_
        self.ux = ux_
        self.uy = uy_
        self.uz = uz_

    def volume(self) -> Float64:
        return (self.ux - self.lx) * (self.uy - self.ly) * (self.uz - self.lz)

    def contains(self, x: Float64, y: Float64, z: Float64) -> Bool:
        return x >= self.lx and x <= self.ux and y >= self.ly and y <= self.uy and z >= self.lz and z <= self.uz

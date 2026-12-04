@fieldwise_init
struct Box3(Copyable, Movable):
    var lx: Float64
    var ly: Float64
    var lz: Float64
    var ux: Float64
    var uy: Float64
    var uz: Float64

    def volume(self) -> Float64:
        return (self.ux - self.lx) * (self.uy - self.ly) * (self.uz - self.lz)

    def contains(self, x: Float64, y: Float64, z: Float64) -> Bool:
        return (
            x >= self.lx and x <= self.ux
            and y >= self.ly and y <= self.uy
            and z >= self.lz and z <= self.uz
        )

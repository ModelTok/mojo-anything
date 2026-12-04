@fieldwise_init
struct Box3(Copyable, Movable):
    var lx: Float64
    var ly: Float64
    var lz: Float64
    var ux: Float64
    var uy: Float64
    var uz: Float64

    def volume(self) -> Float64:
        return (self.ux - self.lx)

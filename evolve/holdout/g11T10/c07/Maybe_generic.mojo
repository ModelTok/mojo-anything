from std.builtin import DType, Scalar


struct Maybe[dt: DType](Copyable, Movable):
    var present: Bool
    var value: Scalar[dt]

    def __init__(out self):
        self.present = False
        self.value = Scalar[dt](0)

    def __init__(out self, v: Scalar[dt]):
        self.present = True
        self.value = v

    def get_or(self, fallback: Scalar[dt]) -> Scalar[dt]:
        return self.value if self.present else fallback

    def has(self) -> Bool:
        return self.present

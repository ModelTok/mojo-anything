struct Maybe[dt: DType](Copyable, Movable):
    var present: Bool
    var value: Scalar[Self.dt]

    def __init__(out self):
        self.present = False
        self.value = Scalar[Self.dt](0)

    @implicit
    def __init__(out self, value: Scalar[Self.dt]):
        self.present = True
        self.value = value

    def get_or(self, fallback: Scalar[Self.dt]) -> Scalar[Self.dt]:
        return self.value if self.present else fallback

    def has(self) -> Bool:
        return self.present

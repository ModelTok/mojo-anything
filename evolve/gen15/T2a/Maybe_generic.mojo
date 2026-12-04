struct Maybe[dt: DType](Copyable, Movable):
    var present: Bool
    var value: Scalar[Self.dt]

    def __init__(out self):
        self.present = False
        self.value = Scalar[Self.dt](0)

    def __init__(out self, v: Scalar[Self.dt]):
        self.present = True
        self.value = v

    def get_or

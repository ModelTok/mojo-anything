@fieldwise_init
struct Maybe[dt: DType](Copyable, Movable):
    var present: Bool
    var value: Scalar[Self.dt]

    def __init__(out self):
        self.present = False
        self.value = Scalar[Self.dt](0)

    def __init__(out self, v: Scalar[Self.dt]):
        self.present = True
        self.value = v

    def get_or(self, fallback: Scalar[Self.dt]) -> Scalar[Self.dt]:
        if self.present:
            return self.value
        return fallback

    def has(self) -> Bool:
        return self.present

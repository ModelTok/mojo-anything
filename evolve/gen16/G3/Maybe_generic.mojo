@fieldwise_init
struct Maybe[dt: Scalar.DType](Copyable, Movable):
    var present: Bool
    var value: Scalar[Self.dt]

    def get_or(self, fallback: Scalar[Self.dt]) -> Scalar[Self.dt]:
        if self.present:
            return self.value
        return fallback

    def has(self) -> Bool:
        return self.present

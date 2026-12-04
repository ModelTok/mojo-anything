@fieldwise_init
struct Maybe[dt: DType](Copyable, Movable):
    var present: Bool
    var value: Scalar[Self.dt]

    def get_or(self, fallback: Scalar[Self.dt]) -> Scalar[Self.dt]:
        if not self.present:
            return fallback
        return self.value

    def has(self) -> Bool:
        return self.present

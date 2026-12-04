struct Stack[T: Copyable & Movable](Copyable, Movable):
    var items: List[Self.T]

    def __init__(out self):
        self.items = List[Self.T]()

    def push(mut self, x: Self.T):
        self.items.append(x)

    def pop(mut self) raises -> Self.T:
        if len(self.items) == 0:
            raise Error("empty")
        var x = self.items[len(self.items) - 1].copy()
        _ = self.items.pop()
        return x

    def top(self) raises -> Self.T:
        if len(self.items) == 0:
            raise Error("empty")
        return self.items[len(self.items) - 1].copy()

    def size(self) -> Int:
        return len(self.items)

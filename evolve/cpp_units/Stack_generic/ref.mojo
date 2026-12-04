struct Stack[T: Copyable & Deinitable](Copyable, Movable):
    var items: List[Self.T]

    def __init__(out self):
        self.items = List[Self.T]()

    def push(mut self, x: Self.T):
        self.items.append(x.copy())

    def pop(mut self) raises -> Self.T:
        if len(self.items) == 0:
            raise Error("empty")
        return self.items.pop()

    def top(self) raises -> Self.T:
        if len(self.items) == 0:
            raise Error("empty")
        return self.items[len(self.items) - 1].copy()

    def size(self) -> Int:
        return len(self.items)

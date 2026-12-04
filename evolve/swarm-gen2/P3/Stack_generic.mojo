struct Stack[T: Copyable & Movable](Copyable, Movable):
    var items: List[T]

    def __init__(out self):
        self.items = List[T]()

    def push(mut self, x: T):
        self.items.append(x)

    def pop(mut self) raises -> T:
        if len(self.items) == 0:
            raise Error("empty")
        var x = self.items[len(self.items) - 1]
        _ = self.items.pop()
        return x^

    def top(self) raises -> T:
        if len(self.items) == 0:
            raise Error("empty")
        return self.items[len(self.items) - 1]

    def size(self) -> Int:
        return len(self.items)

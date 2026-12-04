struct Stack[T: Copyable & Deinitable](Copyable, Deinitable):
    var items: List[Self.T]

    def push(mut self, x: Self.T):
        self.items.append(x)

    def pop(mut self) raises -> Self.T:
        if not self.items:
            raise Error("empty")
        return self.items.pop()

    def top(self) raises -> Self.T:
        if not self.items:
            raise Error("empty")
        return self.items[-1]

    def size(self) -> Int:
        return len(self.items)

comptime T:
    comptime a: Int
    comptime b: Float64
    comptime c: String

@fieldwise_init
struct Stack[T: a | b | c](Copyable, Movable):
    var items: List[T]

    def push(mut self, x: T):
        self.items.append(x)

    def pop(mut self) -> T:
        if len(self.items) == 0:
            raise Error("empty")
        var x = self.items[len(self.items) - 1]
        _ = self.items.pop()
        return x

    def top(self) -> T:
        if len(self.items) == 0:
            raise Error("empty")
        return self.items[len(self.items) - 1]

    def size(self) -> Int:
        return len(self.items)

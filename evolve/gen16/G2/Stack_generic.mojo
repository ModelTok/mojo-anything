struct Stack[T: Copyable, Movable](Copyable, Movable):
    var items: List[T]
    def __init__(out self):
        self.items = List[T]()
    def push(mut self, x: T):
        self.items.append(x)
    def pop(mut self) -> T:
        if self.items.len() == 0:
            raise_error("empty")
        var x = self.items[self.items.len() - 1]
        var i = self.items.len() - 1
        self.items.remove_at(i)
        return x
    def top(self) -> T:
        if self.items.len() == 0:
            raise_error("empty")
        return self.items[self.items.len() - 1]
    def size(self) -> Int:
        return self.items.len()

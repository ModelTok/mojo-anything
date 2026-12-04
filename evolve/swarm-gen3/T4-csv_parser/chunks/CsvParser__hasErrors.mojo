from emberjson import Array, Object, Value

def hasErrors(mut self) raises -> Bool:
    return len(self.errors_) > 0

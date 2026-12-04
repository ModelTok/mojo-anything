from emberjson import Array, Object, Value

def hasErrors(mut self) raises -> Bool:
    return not (len(self.errors_) == 0)

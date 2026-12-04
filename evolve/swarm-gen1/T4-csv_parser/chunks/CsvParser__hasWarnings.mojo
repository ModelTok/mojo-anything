from emberjson import Array, Object, Value

def hasWarnings(mut self) raises -> Bool:
    return len(self.warnings_) > 0

from emberjson import Array, Object, Value

def errors(mut self) raises -> List[Tuple[String, Bool]]:
    return self.errors_.copy()

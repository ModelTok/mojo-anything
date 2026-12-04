from emberjson import Array, Object, Value

def warnings(mut self) raises -> List[Tuple[String, Bool]]:
    return self.warnings_.copy()

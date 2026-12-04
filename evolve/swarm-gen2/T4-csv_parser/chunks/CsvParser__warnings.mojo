from emberjson import Array, Object, Value

def warnings(self) -> List[Tuple[String, Bool]]:
    return self.warnings_.copy()

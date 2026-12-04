def decode(mut self, idf: String, schema: Value) raises -> Value:
    var success = True
    return self.decode(idf, len(idf.as_bytes()), schema, success)

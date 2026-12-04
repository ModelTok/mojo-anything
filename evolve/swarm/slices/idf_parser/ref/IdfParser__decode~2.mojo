def decode(mut self, idf: String, schema: Value, mut success: Bool) raises -> Value:
    return self.decode(idf, len(idf.as_bytes()), schema, success)

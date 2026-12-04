def decode(mut self, idf: String, _idf_size: Int, schema: Value) raises -> Value:
    var success = True
    return self.decode(idf, _idf_size, schema, success)

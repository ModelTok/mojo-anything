def decode(mut self, idf: String, _idf_size: Int, schema: Value, mut success: Bool) raises -> Value:
    success = True
    self.cur_line_num = 1
    self.index_into_cur_line = 0
    self.beginning_of_line_index = 0
    self.idf_size = _idf_size

    if len(idf.as_bytes()) == 0:
        success = False
        return Value(None)

    var index = 0
    return self.parse_idf(idf, index, success, schema)

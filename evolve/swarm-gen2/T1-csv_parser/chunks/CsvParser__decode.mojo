from emberjson import Array, Object, Value

def decode(mut self, csv: String, t_delimiter: UInt8, t_rows_to_skip: Int) raises -> Value:
    if csv.byte_length() == 0:
        self.errors_.append(("CSV File is empty", False))
        self.success = False
        return Value(None)
    self.success = True
    self.cur_line_num = 1
    self.index_into_cur_line = 0
    self.beginning_of_line_index = 0
    self.delimiter = t_delimiter
    self.rows_to_skip = t_rows_to_skip
    self.csv_size = csv.byte_length()
    var index = 0
    return self.parse_csv(csv, index)

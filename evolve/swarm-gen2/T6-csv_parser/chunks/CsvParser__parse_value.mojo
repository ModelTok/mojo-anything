def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)
    var save_i = index
    while True:
        if save_i == self.csv_size:
            break
        var c = csv.as_bytes()[save_i]
        if c == self.delimiter or c == 10 or c == 13:
            break
        save_i += 1
    var diff = save_i - index
    var value = String(csv[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i
    var plus_sign = 0
    if value.as_bytes()[0] == 43:
        plus_sign = 1
    var n = value.byte_length()
    var buf = value.as_bytes()
    var end_ptr = Pointer[UInt8]()
    var val = external_call["strtod", c_double](buf.unsafe_ptr() + plus_sign, UnsafePointer[UnsafePointer[UInt8]](end_ptr))
    var consumed = Int(end_ptr - buf.unsafe_ptr())
    if consumed == plus_sign:
        return self.rtrim(value)
    if consumed != n:
        var initial_ptr = consumed
        while self.delimiter != 32 and consumed != n:
            if value.as_bytes()[consumed] != 32:
                break
            consumed += 1
        if consumed == n:
            index -= (n - initial_ptr)
            self.index_into_cur_line -= (n - initial_ptr)
            return val
        return self.rtrim(value)
    return val

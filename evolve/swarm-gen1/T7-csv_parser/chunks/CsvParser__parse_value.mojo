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
    var value = String(csv[byte=index:index + diff])
    self.index_into_cur_line += diff
    index = save_i
    var plus_sign = 0
    if value.as_bytes()[0] == 43:
        plus_sign = 1
    var value_end = value.byte_length()
    var val: Float64
    var result = _from_chars(value, plus_sign, value_end)
    if result[0] == 1:
        return self.rtrim(value)
    if result[1] != value_end:
        var initial_ptr = result[1]
        while self.delimiter != 32 and result[1] != value_end:
            if value.as_bytes()[result[1]] != 32:
                break
            result[1] += 1
        if result[1] == value_end:
            index -= value_end - initial_ptr
            self.index_into_cur_line -= value_end - initial_ptr
            return val
        return self.rtrim(value)
    return val

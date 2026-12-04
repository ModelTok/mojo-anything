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
    if value.byte_length() > 0 and value.as_bytes()[0] == 43:
        plus_sign = 1
    var value_end = value.byte_length()
    var is_num = True
    var i = plus_sign
    var seen_digit = False
    var seen_dot = False
    var seen_exp = False
    while i < value_end:
        var ch = value.as_bytes()[i]
        if ch >= 48 and ch <= 57:
            seen_digit = True
        elif ch == 46 and not seen_dot and not seen_exp:
            seen_dot = True
        elif (ch == 101 or ch == 69) and seen_digit and not seen_exp:
            seen_exp = True
            if i + 1 < value_end and (value.as_bytes()[i + 1] == 43 or value.as_bytes()[i + 1] == 45):
                i += 1
        else:
            is_num = False
            break
        i += 1
    if not seen_digit:
        is_num = False
    if not is_num:
        return CsvParser.rtrim(value)
    var val = atof(value)
    if i != value_end:
        var initial_ptr = i
        while self.delimiter != 32 and i < value_end:
            if value.as_bytes()[i] != 32:
                break
            i += 1
        if i == value_end:
            index -= (value_end - initial_ptr)
            self.index_into_cur_line -= (value_end - initial_ptr)
            return val
        return CsvParser.rtrim(value)
    return val

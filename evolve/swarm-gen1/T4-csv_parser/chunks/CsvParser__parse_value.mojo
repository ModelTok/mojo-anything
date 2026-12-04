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
    var val: Float64
    var ok = True
    try:
        val = atof(String(value[byte=plus_sign:]))
    except:
        ok = False
    if not ok:
        return CsvParser.rtrim(value)
    var consumed = plus_sign
    var i = plus_sign
    var n = value.byte_length()
    while i < n:
        var b = value.as_bytes()[i]
        if (b >= 48 and b <= 57) or b == 43 or b == 45 or b == 46 or b == 101 or b == 69:
            i += 1
        else:
            break
    consumed = i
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
        return CsvParser.rtrim(value)
    return val

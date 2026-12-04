def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)
    var save_i = index
    while save_i < self.csv_size:
        var c = csv.as_bytes()[save_i]
        if c == self.delimiter or c == 10 or c == 13:
            break
        save_i += 1
    var diff = save_i - index
    var value = String(csv[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i
    var plus_sign = 1 if value.byte_length() > 0 and value.as_bytes()[0] == 43 else 0
    var val: Float64
    try:
        val = atof(value[byte=plus_sign:])
    except:
        return self.rtrim(value)
    var end = value.byte_length()
    var ptr = plus_sign
    var digits = 0
    var dot = False
    var exp = False
    while ptr < end:
        var b = value.as_bytes()[ptr]
        if b >= 48 and b <= 57:
            digits += 1
        elif b == 46 and not dot and not exp:
            dot = True
        elif (b == 101 or b == 69) and digits > 0 and not exp:
            exp = True
            if ptr + 1 < end and (value.as_bytes()[ptr + 1] == 43 or value.as_bytes()[ptr + 1] == 45):
                ptr += 1
        else:
            break
        ptr += 1
    if digits == 0:
        return self.rtrim(value)
    if ptr != end:
        var initial_ptr = ptr
        while self.delimiter != 32 and ptr < end:
            if value.as_bytes()[ptr] != 32:
                break
            ptr += 1
        if ptr == end:
            index -= end - initial_ptr
            self.index_into_cur_line -= end - initial_ptr
            return Value(val)
        return self.rtrim(value)
    return Value(val)

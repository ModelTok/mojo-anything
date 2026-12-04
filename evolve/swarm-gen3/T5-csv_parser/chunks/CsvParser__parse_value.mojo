def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)
    var save_i = index
    while save_i != self.csv_size:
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
    try:
        val = atof(String(value[byte=plus_sign:]))
    except:
        return self.rtrim(value)
    var end = value.byte_length()
    var ptr = plus_sign
    var digits = 0
    var i = plus_sign
    if i < end and (value.as_bytes()[i] == 45 or value.as_bytes()[i] == 43):
        i += 1
    while i < end and value.as_bytes()[i] >= 48 and value.as_bytes()[i] <= 57:
        i += 1
        digits += 1
    if digits == 0:
        return self.rtrim(value)
    if i < end and value.as_bytes()[i] == 46:
        i += 1
        while i < end and value.as_bytes()[i] >= 48 and value.as_bytes()[i] <= 57:
            i += 1
    if i < end and (value.as_bytes()[i] == 101 or value.as_bytes()[i] == 69):
        var j = i + 1
        if j < end and (value.as_bytes()[j] == 45 or value.as_bytes()[j] == 43):
            j += 1
        var edigits = 0
        while j < end and value.as_bytes()[j] >= 48 and value.as_bytes()[j] <= 57:
            j += 1
            edigits += 1
        if edigits > 0:
            i = j
    ptr = i
    if ptr != end:
        var initial_ptr = ptr
        while self.delimiter != 32 and ptr != end:
            if value.as_bytes()[ptr] != 32:
                break
            ptr += 1
        if ptr == end:
            index -= end - initial_ptr
            self.index_into_cur_line -= end - initial_ptr
            return val
        return self.rtrim(value)
    return val

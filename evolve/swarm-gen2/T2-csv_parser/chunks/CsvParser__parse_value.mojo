from emberjson import Array, Object, Value
from std.math import isnan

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
    var plus_sign = 0
    if value.byte_length() > 0 and value.as_bytes()[0] == 43:
        plus_sign = 1
    var val: Float64
    var ok = True
    try:
        val = atof(String(value[byte=plus_sign:value.byte_length()]))
    except:
        ok = False
    if not ok:
        return CsvParser.rtrim(value)
    var end = value.byte_length()
    var ptr = plus_sign
    while ptr < end:
        var ch = value.as_bytes()[ptr]
        if ch == 46 or ch == 45 or ch == 43 or (ch >= 48 and ch <= 57) or ch == 101 or ch == 69:
            ptr += 1
        else:
            break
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
        return CsvParser.rtrim(value)
    return val

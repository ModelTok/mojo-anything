from emberjson import Array, Object, Value
from std.str import atof

def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)
    var save_i = index
    while save_i != self.csv_size:
        var c = csv[byte=save_i]
        if c == self.delimiter or c == 10 or c == 13:
            break
        save_i += 1
    var diff = save_i - index
    var value = String(csv[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i
    var n = value.byte_length()
    if n == 0:
        return CsvParser.rtrim(value)
    var plus_sign = 1 if value[byte=0] == 43 else 0
    var val = atof(value)
    var parsed_len = 0
    var i = plus_sign
    if i < n and (value[byte=i] == 43 or value[byte=i] == 45):
        i += 1
    var digits = 0
    while i < n and value[byte=i] >= 48 and value[byte=i] <= 57:
        i += 1
        digits += 1
    if digits > 0:
        if i < n and value[byte=i] == 46:
            i += 1
            while i < n and value[byte=i] >= 48 and value[byte=i] <= 57:
                i += 1
        if i < n and (value[byte=i] == 101 or value[byte=i] == 69):
            var j = i + 1
            if j < n and (value[byte=j] == 43 or value[byte=j] == 45):
                j += 1
            var ed = 0
            while j < n and value[byte=j] >= 48 and value[byte=j] <= 57:
                j += 1
                ed += 1
            if ed > 0:
                i = j
        parsed_len = i
    if digits == 0:
        return CsvParser.rtrim(value)
    if parsed_len != n:
        var initial_ptr = parsed_len
        var p = parsed_len
        while self.delimiter != 32 and p != n:
            if value[byte=p] != 32:
                break
            p += 1
        if p == n:
            index -= n - initial_ptr
            self.index_into_cur_line -= n - initial_ptr
            return val
        return CsvParser.rtrim(value)
    return val

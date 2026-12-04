from emberjson import Array, Object, Value
from std.math import isnan, isinf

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
    var val: Float64
    try:
        val = atof(String(value[byte=plus_sign:value.byte_length()]))
    except:
        return self.rtrim(value)
    var i = plus_sign
    var seen_digit = False
    var seen_dot = False
    var seen_exp = False
    while i < value.byte_length():
        var b = value.as_bytes()[i]
        if b >= 48 and b <= 57:
            seen_digit = True
            i += 1
        elif b == 46 and not seen_dot and not seen_exp:
            seen_dot = True
            i += 1
        elif (b == 101 or b == 69) and seen_digit and not seen_exp:
            seen_exp = True
            i += 1
            if i < value.byte_length() and (value.as_bytes()[i] == 43 or value.as_bytes()[i] == 45):
                i += 1
        else:
            break
    var consumed = i
    if not seen_digit:
        return self.rtrim(value)
    if consumed != value.byte_length():
        var initial_ptr = consumed
        while self.delimiter != 32 and consumed != value.byte_length():
            if value.as_bytes()[consumed] != 32:
                break
            consumed += 1
        if consumed == value.byte_length():
            index -= value.byte_length() - initial_ptr
            self.index_into_cur_line -= value.byte_length() - initial_ptr
            return val
        return self.rtrim(value)
    return val

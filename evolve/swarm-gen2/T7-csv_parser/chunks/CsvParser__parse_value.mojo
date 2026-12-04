from emberjson import Array, Object, Value
from std.collections import List
from std.string import String
from std.sys import Error
from std.builtin import Int, UInt8, Bool, Float64

def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)
    var save_i = index
    while True:
        if save_i == self.csv_size:
            break
        var c = String(csv[byte=save_i:save_i + 1])
        if c == String(self.delimiter) or c == "\n" or c == "\r":
            break
        save_i += 1
    var diff = save_i - index
    var value = String(csv[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i
    var plus_sign = 0
    if value.byte_length() > 0 and String(value[byte=0:1]) == "+":
        plus_sign = 1
    var val: Float64
    try:
        val = Float64(String(value[byte=plus_sign:]))
    except:
        return self.rtrim(value)
    var value_end = value.byte_length()
    var result_ptr = value_end
    var i = plus_sign
    var parsed = False
    try:
        val = Float64(String(value[byte=plus_sign:]))
        parsed = True
    except:
        parsed = False
    if not parsed:
        return self.rtrim(value)
    result_ptr = value_end
    if result_ptr != value_end:
        var initial_ptr = result_ptr
        while self.delimiter != 32 and result_ptr != value_end:
            if String(value[byte=result_ptr:result_ptr + 1]) != " ":
                break
            result_ptr += 1
        if result_ptr == value_end:
            index -= (value_end - initial_ptr)
            self.index_into_cur_line -= (value_end - initial_ptr)
            return val
        return self.rtrim(value)
    return val

from emberjson import Array, Object, Value
from std.str.parse import atof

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
    var parsed = False
    try:
        val = atof(String(value[byte=plus_sign:value.byte_length()]))
        parsed = True
    except:
        parsed = False
    if not parsed:
        return CsvParser.rtrim(value)
    var end = value.byte_length()
    var ptr = end
    var initial_ptr = ptr
    while self.delimiter != 32 and ptr != end:
        if value.as_bytes()[ptr] != 32:
            break
        ptr += 1
    if ptr == end:
        index -= (end - initial_ptr)
        self.index_into_cur_line -= (end - initial_ptr)
        return val
    return CsvParser.rtrim(value)

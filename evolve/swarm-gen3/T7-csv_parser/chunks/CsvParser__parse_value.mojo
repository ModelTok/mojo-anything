def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)
    var save_i = index
    while True:
        if save_i == self.csv_size:
            break
        var c = csv[byte=save_i]
        if c == self.delimiter or c == 10 or c == 13:
            break
        save_i += 1
    var diff = save_i - index
    var value = String(csv[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i
    var plus_sign = 0
    if value.byte_length() > 0 and value[byte=0] == 43:
        plus_sign = 1
    var value_end = value.byte_length()
    var val: Float64
    var result_ptr = plus_sign
    var result_ec = 0
    var i = plus_sign
    var seen_digit = False
    var seen_dot = False
    var seen_exp = False
    var exp_sign = 1
    var exp_val = 0
    var mantissa = 0.0
    var frac_div = 1.0
    var neg = False
    if i < value_end and (value[byte=i] == 45 or value[byte=i] == 43):
        neg = value[byte=i] == 45
        i += 1
    while i < value_end:
        var d = value[byte=i]
        if d >= 48 and d <= 57:
            seen_digit = True
            if seen_exp:
                exp_val = exp_val * 10 + Int(d - 48)
            elif seen_dot:
                frac_div *= 10.0
                mantissa += Float64(d - 48) / frac_div
            else:
                mantissa = mantissa * 10.0 + Float64(d - 48)
            i += 1
        elif d == 46 and not seen_dot and not seen_exp:
            seen_dot = True
            i += 1
        elif (d == 101 or d == 69) and seen_digit and not seen_exp:
            seen_exp = True
            i += 1
            if i < value_end and (value[byte=i] == 45 or value[byte=i] == 43):
                if value[byte=i] == 45:
                    exp_sign = -1
                i += 1
        else:
            break
    if not seen_digit:
        result_ec = 1
    else:
        result_ptr = i
        var total_exp = exp_sign * exp_val
        var scale = 1.0
        var k = 0
        while k < (total_exp if total_exp >= 0 else -total_exp):
            scale *= 10.0
            k += 1
        if total_exp >= 0:
            val = mantissa * scale
        else:
            val = mantissa / scale
        if neg:
            val = -val
    if result_ec == 1 or result_ec == 2:
        return Value(CsvParser.rtrim(value))
    if result_ptr != value_end:
        var initial_ptr = result_ptr
        while self.delimiter != 32 and result_ptr != value_end:
            if value[byte=result_ptr] != 32:
                break
            result_ptr += 1
        if result_ptr == value_end:
            index -= (value_end - initial_ptr)
            self.index_into_cur_line -= (value_end - initial_ptr)
            return Value(val)
        return Value(CsvParser.rtrim(value))
    return Value(val)

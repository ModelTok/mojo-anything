from std.utils.numerics import inf, nan


def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
    self.eat_whitespace(csv, index)

    var b = csv.as_bytes()
    var save_i = index

    while True:
        if save_i == self.csv_size:
            break
        var c = b[save_i]
        if c == self.delimiter or c == 10 or c == 13:
            break
        save_i += 1

    var diff = save_i - index
    var value = String(csv[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i

    var vb = value.as_bytes()
    var n = len(vb)
    var plus_sign = 0
    if n > 0 and vb[0] == 43:  # '+'
        plus_sign = 1

    # fast_float::from_chars over [plus_sign, n), chars_format::general: an optional '-', then a
    # decimal with an optional exponent, or nan / inf / infinity in any case. `end` is where the
    # parse stopped; ok is False for invalid_argument.
    def is_digit(i: Int) {imm} -> Bool:
        return i < n and vb[i] >= 48 and vb[i] <= 57

    def lower_is(i: Int, word: String) {imm} -> Bool:
        var w = word.as_bytes()
        if i + len(w) > n:
            return False
        for k in range(len(w)):
            var c = vb[i + k]
            if c >= 65 and c <= 90:
                c += 32
            if c != w[k]:
                return False
        return True

    var ok = True
    var end = plus_sign
    var val: Float64 = 0.0
    var i = plus_sign
    var negative = False
    if i < n and vb[i] == 45:  # '-'
        negative = True
        i += 1
    var digits_start = i
    while is_digit(i):
        i += 1
    var digits = i - digits_start
    if i < n and vb[i] == 46:  # '.'
        var frac_start = i + 1
        var j = frac_start
        while is_digit(j):
            j += 1
        digits += j - frac_start
        if digits > 0:
            i = j
    if digits > 0:
        if i < n and (vb[i] == 101 or vb[i] == 69):  # 'e' or 'E'
            var j = i + 1
            if j < n and (vb[j] == 43 or vb[j] == 45):
                j += 1
            if is_digit(j):
                while is_digit(j):
                    j += 1
                i = j
        end = i
        val = atof(String(value[byte=plus_sign:end]))
    elif lower_is(i, "nan"):
        end = i + 3
        if end < n and vb[end] == 40:  # "nan(n-char-sequence)"
            var j = end + 1
            while j < n and ((vb[j] >= 48 and vb[j] <= 57) or (vb[j] >= 65 and vb[j] <= 90) or (vb[j] >= 97 and vb[j] <= 122) or vb[j] == 95):
                j += 1
            if j < n and vb[j] == 41:
                end = j + 1
        val = -nan[DType.float64]() if negative else nan[DType.float64]()
    elif lower_is(i, "inf"):
        end = i + 8 if lower_is(i, "infinity") else i + 3
        val = -inf[DType.float64]() if negative else inf[DType.float64]()
    else:
        ok = False

    if not ok:
        return Value(CsvParser.rtrim(value))
    if end != n:
        var initial = end
        var p = end
        while self.delimiter != 32 and p != n:
            if vb[p] != 32:
                break
            p += 1
        if p == n:
            index -= n - initial
            self.index_into_cur_line -= n - initial
            return Value(val)
        return Value(CsvParser.rtrim(value))

    return Value(val)

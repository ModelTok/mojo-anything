from std.utils.numerics import inf, nan


def parse_number(mut self, idf: String, mut index: Int) raises -> Value:
    self.eat_whitespace(idf, index)

    var b = idf.as_bytes()
    var save_i = index
    while True:
        if save_i == self.idf_size:
            break
        var c = b[save_i]
        if c == 33 or c == 44 or c == 59 or c == 13 or c == 10:  # ! , ; \r \n
            break
        save_i += 1

    var diff = save_i - index
    var value = String(idf[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i

    var vb = value.as_bytes()
    var n = len(vb)

    # FromChars::from_chars into an int: spaces skipped, then std::from_chars: an optional '-' and
    # digits, out of range beyond 32 bits. int_end is where the digits stop.
    var p = 0
    while p < n and vb[p] == 32:
        p += 1
    var int_ok = False
    var int_end = p
    var int_val = 0
    if p < n:
        var q = p
        var neg = False
        if vb[q] == 45:  # '-'
            neg = True
            q += 1
        var d0 = q
        var acc = 0
        var big = False
        while q < n and vb[q] >= 48 and vb[q] <= 57:
            if not big:
                acc = acc * 10 + Int(vb[q] - 48)
                if acc > 2147483648:
                    big = True
            q += 1
        if q > d0:
            int_end = q
            var v = -acc if neg else acc
            if not big and v >= -2147483648 and v <= 2147483647:
                int_ok = True
                int_val = v

    # convert_int
    if int_ok:
        if int_end == n:
            return Value(int_val)
        var c = vb[int_end]
        if c != 46 and c != 101 and c != 69:  # not '.', 'e' or 'E'
            var r = int_end
            while r != n:
                if vb[r] != 32:
                    break
                r += 1
            if r == n:
                index -= n - int_end
                self.index_into_cur_line -= n - int_end
                return Value(int_val)
            return Value(IdfParser.rtrim(value))

    # convert_double: fast_float::from_chars after a leading '+', chars_format::general: an
    # optional '-', then a decimal with an optional exponent, or nan / inf / infinity in any case;
    # out of range is not reported (1e400 is inf). end is where the parse stopped.
    var plus_sign = 0
    if n > 0 and vb[0] == 43:  # '+'
        plus_sign = 1

    def is_digit(i: Int) {imm} -> Bool:
        return i < n and vb[i] >= 48 and vb[i] <= 57

    def lower_is(i: Int, word: String) {imm} -> Bool:
        var w = word.as_bytes()
        if i + len(w) > n:
            return False
        for k in range(len(w)):
            var ch = vb[i + k]
            if ch >= 65 and ch <= 90:
                ch += 32
            if ch != w[k]:
                return False
        return True

    var end: Int
    var val: Float64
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
            while j < n and (
                (vb[j] >= 48 and vb[j] <= 57) or (vb[j] >= 65 and vb[j] <= 90) or (vb[j] >= 97 and vb[j] <= 122) or vb[j] == 95
            ):
                j += 1
            if j < n and vb[j] == 41:
                end = j + 1
        val = -nan[DType.float64]() if negative else nan[DType.float64]()
    elif lower_is(i, "inf"):
        end = i + 8 if lower_is(i, "infinity") else i + 3
        val = -inf[DType.float64]() if negative else inf[DType.float64]()
    else:
        return Value(IdfParser.rtrim(value))

    if end != n:
        var r = end
        while r != n:
            if vb[r] != 32:
                break
            r += 1
        if r == n:
            index -= n - end
            self.index_into_cur_line -= n - end
            return Value(val)
        return Value(IdfParser.rtrim(value))
    return Value(val)

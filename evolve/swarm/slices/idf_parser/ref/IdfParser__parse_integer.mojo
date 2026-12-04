from std.ffi import external_call
from std.utils.numerics import inf, nan


def parse_integer(mut self, idf: String, mut index: Int) raises -> Value:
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
    var string_value = String(idf[byte=index:save_i])
    self.index_into_cur_line += diff
    index = save_i

    var vb = string_value.as_bytes()
    var n = len(vb)

    # FromChars::from_chars into an int: spaces skipped, then std::from_chars: an optional '-' and
    # digits, out of range beyond 32 bits.
    var p = 0
    while p < n and vb[p] == 32:
        p += 1
    var int_ok = False
    var int_end = p
    var int_value = 0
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
                int_value = v
    if not int_ok:
        # Failure, return the string
        return Value(IdfParser.rtrim(string_value))
    if int_end == n:
        return Value(int_value)

    # Didn't use the entire string, try again via double conversion + rounding: fast_float's
    # from_chars after a leading '+' (a decimal with an optional exponent, or nan / inf), which
    # takes the longest prefix it can.
    var plus_sign = 0
    if vb[0] == 43:  # '+'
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

    var double_value: Float64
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
        double_value = atof(String(string_value[byte=plus_sign:i]))
    elif lower_is(i, "nan"):
        double_value = -nan[DType.float64]() if negative else nan[DType.float64]()
    elif lower_is(i, "inf"):
        double_value = -inf[DType.float64]() if negative else inf[DType.float64]()
    else:
        # Failure, return the string
        return Value(IdfParser.rtrim(string_value))
    # SAFETY: round of the C library (std::round, halves away from zero); a double in and out.
    int_value = Int(external_call["round", Float64](double_value))
    return Value(int_value)

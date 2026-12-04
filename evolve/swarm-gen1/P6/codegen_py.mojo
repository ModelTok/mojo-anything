def parse_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    var neg = False
    if s[byte=0] == 45 or s[byte=0] == 43:
        neg = s[byte=0] == 45
        i = 1
    if i >= s.byte_length():
        return False
    var limit = 9223372036854775807
    if neg:
        limit = 9223372036854775808
    var n = 0
    while i < s.byte_length():
        var c = s[byte=i]
        if c < 48 or c > 57:
            return False
        var d = c - 48
        if n > (limit - d) // 10:
            return False
        n = n * 10 + d
        i += 1
    return True

def parse_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == 45 or s[byte=0] == 43:
        i = 1
    var digits = 0
    while i < s.byte_length() and s[byte=i] >= 48 and s[byte=i] <= 57:
        digits += 1
        i += 1
    if i < s.byte_length() and s[byte=i] == 46:
        i += 1
        while i < s.byte_length

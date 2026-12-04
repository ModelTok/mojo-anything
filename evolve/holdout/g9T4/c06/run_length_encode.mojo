def run_length_encode(s: String) -> String:
    var n = s.byte_length()
    var result = String("")
    var i = 0
    var b = s.as_bytes()
    while i < n:
        var c = b[i]
        var run = 1
        while i + run < n and b[i + run] == c:
            run += 1
        result += String(s[byte=i:i + 1])
        result += String(run)
        i += run
    return result

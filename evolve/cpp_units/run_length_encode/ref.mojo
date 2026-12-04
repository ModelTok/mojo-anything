def run_length_encode(s: String) -> String:
    var n = s.byte_length()
    var result = String("")
    var i = 0
    while i < n:
        var c = String(s[byte=i])
        var run = 1
        while i + run < n and String(s[byte=i + run]) == c:
            run += 1
        result += c
        result += String(run)
        i += run
    return result

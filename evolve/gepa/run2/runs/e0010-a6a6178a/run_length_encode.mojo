def run_length_encode(s: String) -> String:
    var n = s.byte_length()
    var result = String("")
    var i = 0
    var bytes = s.as_bytes()
    while i < n:
        var c = bytes[i]
        var run = 1
        while i + run < n and bytes[i + run] == c:
            run += 1
        result += String(chr(Int(c)))
        result += String(run)
        i += run
    return result

from std.string import String

def run_length_encode(s: String) -> String:
    var n = s.byte_length()
    var result = String("")
    var i = 0
    while i < n:
        var c = s.as_bytes()[i]
        var run = 1
        while i + run < n and s.as_bytes()[i + run] == c:
            run += 1
        result += String(chr(Int(c)))
        result += String(run)
        i += run
    return result

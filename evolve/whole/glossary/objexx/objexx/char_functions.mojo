# char.functions: char Functions (ObjexxFCL/char.functions.hh)
#
# char is Int8: plain char is signed on x86-64 (the EnergyPlus build), so
# static_cast< int >( c ) of a byte >= 128 is negative and the 192..223 / 224..255 branches
# below can never match there: only ASCII letters change case, as in the C++ build.


# Lowercased 8-bit ASCII char
def to_lower(c: Int8) -> Int8:
    var i = Int(c)
    return Int8(i + 32) if (((65 <= i) and (i <= 90)) or ((192 <= i) and (i <= 223))) else Int8(i)


# Uppercased 8-bit ASCII char
def to_upper(c: Int8) -> Int8:
    var i = Int(c)
    return Int8(i - 32) if (((97 <= i) and (i <= 122)) or ((224 <= i) and (i <= 255))) else Int8(i)


# char == char Case-Insensitively
def equali(c: Int8, d: Int8) -> Bool:
    return to_lower(c) == to_lower(d)


# Uppercase a char (C++ returns char &; Mojo cannot return a reference to a register-passable
# argument, so the uppercased value is returned and the argument is modified in place)
def uppercase(mut c: Int8) -> Int8:
    c = to_upper(c)
    return c

# string.functions: string Functions (ObjexxFCL/string.functions.hh, string.functions.cc)
#
# std::string_view / std::string const & -> String (read); std::string & -> mut String.
# char -> Int8 (signed, as on x86-64). Positions and lengths (std::string::size_type) are
# UInt64 with npos = UInt64.MAX, so len_trim's "npos + 1 == 0" trick works as in C++.
# Strings are handled as bytes, as std::string does. len and index collide with Mojo
# built-ins: len_, index_.
#
# The _find* helpers are std::string_view's find, rfind, find_first_of, find_last_of,
# find_first_not_of and find_last_not_of (library calls the C++ makes), on bytes.

from .char_functions import to_lower, to_upper
from .char_functions import equali as _char_equali, uppercase as _char_uppercase

comptime npos: UInt64 = UInt64.MAX  # std::string::npos


def _b(s: String, i: Int) -> Int8:
    return Int8(s.as_bytes()[i])


def _n(s: String) -> Int:
    return s.byte_length()


def _sub(s: String, pos: Int, count: Int) -> String:
    # std::string( s.substr( pos, count ) ) on bytes
    var e = min(pos + count, _n(s))
    return String(unsafe_from_utf8=s.as_bytes()[pos:e])


def _spaces(n: Int) -> String:
    # std::string( n, ' ' )
    var r = String()
    for _ in range(n):
        r += " "
    return r^


def _find(s: String, t: String) -> UInt64:
    var n = _n(s)
    var m = _n(t)
    if m == 0:
        return 0
    if m > n:
        return npos
    for i in range(n - m + 1):
        var ok = True
        for k in range(m):
            if s.as_bytes()[i + k] != t.as_bytes()[k]:
                ok = False
                break
        if ok:
            return UInt64(i)
    return npos


def _rfind(s: String, t: String) -> UInt64:
    var n = _n(s)
    var m = _n(t)
    if m > n:
        return npos
    var i = n - m
    while i >= 0:
        var ok = True
        for k in range(m):
            if s.as_bytes()[i + k] != t.as_bytes()[k]:
                ok = False
                break
        if ok:
            return UInt64(i)
        i -= 1
    return npos


def _find(s: String, c: Int8) -> UInt64:
    for i in range(_n(s)):
        if _b(s, i) == c:
            return UInt64(i)
    return npos


def _rfind(s: String, c: Int8) -> UInt64:
    var i = _n(s) - 1
    while i >= 0:
        if _b(s, i) == c:
            return UInt64(i)
        i -= 1
    return npos


def _in(t: String, c: Int8) -> Bool:
    for k in range(_n(t)):
        if _b(t, k) == c:
            return True
    return False


def _find_first_of(s: String, t: String) -> UInt64:
    for i in range(_n(s)):
        if _in(t, _b(s, i)):
            return UInt64(i)
    return npos


def _find_last_of(s: String, t: String) -> UInt64:
    var i = _n(s) - 1
    while i >= 0:
        if _in(t, _b(s, i)):
            return UInt64(i)
        i -= 1
    return npos


def _find_first_not_of(s: String, c: Int8) -> UInt64:
    for i in range(_n(s)):
        if _b(s, i) != c:
            return UInt64(i)
    return npos


def _find_last_not_of(s: String, c: Int8) -> UInt64:
    var i = _n(s) - 1
    while i >= 0:
        if _b(s, i) != c:
            return UInt64(i)
        i -= 1
    return npos


comptime _SPACE: Int8 = 32


# Predicate /////

# string is Blank?
def is_blank(s: String) -> Bool:
    return True if _n(s) == 0 else _find_first_not_of(s, _SPACE) == npos


# string is Not Blank?
def not_blank(s: String) -> Bool:
    return not is_blank(s)


# string has a string?
def has(s: String, t: String) -> Bool:
    return _find(s, t) != npos


# string has a Character?
def has(s: String, c: Int8) -> Bool:
    return _find(s, c) != npos


# string has a String/Character Case-Insensitively?
def hasi(s: String, t: String) -> Bool:
    return indexi(s, t) != npos


# string has a String/Character Case-Insensitively?
def hasi(s: String, c: Int8) -> Bool:
    return indexi(s, c) != npos


# Has a Prefix Case-Optionally?
def has_prefix(s: String, pre: String, exact_case: Bool = True) -> Bool:
    var pre_len = _n(pre)
    if pre_len == 0:
        return False
    elif _n(s) < pre_len:
        return False
    elif exact_case:
        for i in range(pre_len):
            if _b(s, i) != _b(pre, i):
                return False
        return True
    else:
        for i in range(pre_len):
            if not _char_equali(_b(s, i), _b(pre, i)):
                return False
        return True


# Has a Prefix Case-Insensitively?
def has_prefixi(s: String, pre: String) -> Bool:
    return has_prefix(s, pre, False)


# Comparison /////

# char == char Case-Insensitively?
def equali_char(c: Int8, d: Int8) -> Bool:
    return to_lower(c) == to_lower(d)


# char == char Case-Insensitively (char.functions.hh, which string.functions.hh includes; one
# overload set, as Mojo cannot import two modules' functions of one name side by side)
def equali(c: Int8, d: Int8) -> Bool:
    return _char_equali(c, d)


# string == string Case-Insensitively?
def equali(s: String, t: String) -> Bool:
    var s_len = _n(s)
    if s_len != _n(t):
        return False
    for i in range(s_len):
        if to_lower(_b(s, i)) != to_lower(_b(t, i)):
            return False
    return True


# char < char Case-Insensitively?
def lessthani_char(c: Int8, d: Int8) -> Bool:
    return to_lower(c) < to_lower(d)


# string < string Case-Insensitively?  (std::lexicographical_compare with lessthani_char)
def lessthani(s: String, t: String) -> Bool:
    var n = _n(s)
    var m = _n(t)
    var i = 0
    while i < n and i < m:
        if lessthani_char(_b(s, i), _b(t, i)):
            return True
        if lessthani_char(_b(t, i), _b(s, i)):
            return False
        i += 1
    return (i == n) and (i != m)


# Inspector /////

# Length
def len_(s: String) -> UInt64:
    return UInt64(_n(s))


# Length Space-Trimmed
def len_trim(s: String) -> UInt64:
    return _find_last_not_of(s, _SPACE) + 1  # Works if npos returned: npos + 1 == 0


# Index of a Substring
def index_(s: String, t: String, last: Bool = False) -> UInt64:
    return _rfind(s, t) if last else _find(s, t)


# Index of a Character
def index_(s: String, c: Int8, last: Bool = False) -> UInt64:
    return _rfind(s, c) if last else _find(s, c)


# Index of a Substring Case-Insensitively
def indexi(s: String, t: String, last: Bool = False) -> UInt64:
    var n = _n(s)
    var m = _n(t)
    if last:
        # std::find_end: last match; an empty t or no match gives s.end() -> npos
        if m == 0 or m > n:
            return npos
        var i = n - m
        while i >= 0:
            var ok = True
            for k in range(m):
                if not equali_char(_b(s, i + k), _b(t, k)):
                    ok = False
                    break
            if ok:
                return UInt64(i)
            i -= 1
        return npos
    else:
        # std::search: first match; an empty t matches at s.begin(), which is s.end() if s is empty
        if m == 0:
            return npos if n == 0 else 0
        if m > n:
            return npos
        for i in range(n - m + 1):
            var ok = True
            for k in range(m):
                if not equali_char(_b(s, i + k), _b(t, k)):
                    ok = False
                    break
            if ok:
                return UInt64(i)
        return npos


# Index of a Character Case-Insensitively
# (The C++ backward loop `i >= e` on an unsigned i never ends by itself: with no match it
#  wraps and reads out of bounds, which is undefined. Here it stops at 0 and returns npos.)
def indexi(s: String, c: Int8, last: Bool = False) -> UInt64:
    if last:
        var i = _n(s) - 1
        while i >= 0:
            if equali_char(_b(s, i), c):
                return UInt64(i)
            i -= 1
    else:
        for i in range(_n(s)):
            if equali_char(_b(s, i), c):
                return UInt64(i)
    return npos


# Find any Characters of Another String
def scan(s: String, t: String, last: Bool = False) -> UInt64:
    return _find_last_of(s, t) if last else _find_first_of(s, t)


# Find any Characters of Another String (a single character)
def scan(s: String, c: Int8, last: Bool = False) -> UInt64:
    return _rfind(s, c) if last else _find(s, c)


# Modifier /////

# Uppercase a char (char.functions.hh; see equali above)
def uppercase(mut c: Int8) -> Int8:
    return _char_uppercase(c)


# Uppercase a string
def uppercase(mut s: String) -> ref[s] String:
    var b = List[UInt8](capacity=_n(s))
    for i in range(_n(s)):
        var c = _b(s, i)
        b.append(UInt8(_char_uppercase(c)))
    s = String(unsafe_from_utf8=Span(b))
    return s


# Strip Space from a string's Tails
def strip(mut s: String) -> ref[s] String:
    if _n(s) != 0:
        var ib = _find_first_not_of(s, _SPACE)
        var ie = _find_last_not_of(s, _SPACE)
        if (ib == npos) or (ie == npos):  # All of string is ' '
            s = String()
        else:
            var e = Int(ie)
            if e < _n(s) - 1:
                s = _sub(s, 0, e + 1)
            if ib > 0:
                s = _sub(s, Int(ib), _n(s))
    return s


# Strip Space from a string's Right Tail
def rstrip(mut s: String) -> ref[s] String:
    if _n(s) != 0:
        var ie = _find_last_not_of(s, _SPACE)
        if ie == npos:  # All of string is ' '
            s = String()
        else:
            var e = Int(ie)
            if e < _n(s) - 1:
                s = _sub(s, 0, e + 1)
    return s


# Pare a string to a Specified Length
def pare(mut s: String, len: UInt64) -> ref[s] String:
    if UInt64(_n(s)) > len:
        s = _sub(s, 0, Int(len))  # Pare
    return s


# Generator /////

# Uppercased Copy of a string
def uppercased(s: String) -> String:
    var t = s.copy()
    _ = uppercase(t)
    return t^


# Left-Justified Copy of a string
def ljustified(s: String) -> String:
    var off = _find_first_not_of(s, _SPACE)
    if (off > 0) and (off != npos):
        return _sub(s, Int(off), _n(s)) + _spaces(Int(off))
    else:
        return s.copy()


# Right-Justified Copy of a string
def rjustified(s: String) -> String:
    var s_len_trim = len_trim(s)
    var off = UInt64(_n(s)) - s_len_trim
    if off > 0:
        return _spaces(Int(off)) + _sub(s, 0, Int(s_len_trim))
    else:
        return s.copy()


# Trailing Space Trimmed Copy of a string
def trimmed(s: String) -> String:
    if _n(s) == 0:  # Empty string
        return String()
    else:
        var ie = _find_last_not_of(s, _SPACE)
        if ie == npos:  # Blank string: return empty string
            return String()
        elif Int(ie) < _n(s) - 1:  # Trimmed
            return _sub(s, 0, Int(ie) + 1)
        else:  # Unchanged
            return s.copy()


# Space Stripped from a string's Tails Copy of a string
def stripped(s: String) -> String:
    if _n(s) == 0:
        return String()
    else:
        var ib = _find_first_not_of(s, _SPACE)
        var ie = _find_last_not_of(s, _SPACE)
        if (ib == npos) or (ie == npos):  # All of string is ' '
            return String()  # Return empty string
        else:
            return _sub(s, Int(ib), Int(ie - ib + 1))


# Sized to a Specified Length Copy of a string
def sized(s: String, len: UInt64) -> String:
    var s_len = UInt64(_n(s))
    if s_len < len:  # Right-padded
        return s + _spaces(Int(len - s_len))
    elif s_len == len:  # Unchanged
        return s.copy()
    else:  # Truncated
        return _sub(s, 0, Int(len))

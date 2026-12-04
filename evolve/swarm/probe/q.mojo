from json import parse_json, write_json, json_float
from emberjson import Value, Array, Object


@fieldwise_init
struct Token(Copyable, Movable, Equatable, ImplicitlyCopyable):
    var value: Int
    comptime NONE = Token(0)
    comptime FILE_END = Token(1)

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value

    def __ne__(self, other: Self) -> Bool:
        return self.value != other.value


struct P(Copyable, Movable):
    var errors_: List[Tuple[String, Bool]]
    var delimiter: UInt8

    def __init__(out self):
        self.errors_ = List[Tuple[String, Bool]]()
        self.delimiter = 44

    def tok(mut self, csv: String, mut index: Int) raises -> Token:
        if index == len(csv.as_bytes()):
            return Token.FILE_END
        index += 1
        return Token.NONE


def main() raises:
    var s = "a\x01b\téé\"\\ \n"
    print(len(s.as_bytes()))
    var l = List[Tuple[String, Bool]]()
    l.append((String("x"), True))
    var p = P()
    p.errors_ = l.copy()
    var i = 0
    var t = p.tok("ab", i)
    print(t == Token.NONE, i, p.errors_[0][0], p.errors_[0][1])
    var v = parse_json('{"header": ["a"], "values": [[1.5, null]]}')
    var a = Array()
    a.append(json_float(-0.0))
    a.append(Value(String("q")))
    a.append(v.copy())
    print(write_json(Value(a^)))

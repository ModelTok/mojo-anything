from emberjson import Array, Object, Value
from json import write_json


def push(mut cols: Value) raises:
    cols.array().append(Value(Array()))
    cols.array()[0].array().append(Value(None))
    cols.array()[0].array().append(Value(1.5))


def main() raises:
    var cols = Value(Array())
    push(cols)
    print(write_json(cols), len(cols.array()))
    var o = Object()
    o["header"] = Value(Array())
    o["values"] = cols.copy()
    print(write_json(Value(o^)))
    for s in ["0.1", "0.01", "-.25e-3", "4e2", "1.", "2.5", "1e400", "123456789012345678901234567890", "2.2250738585072011e-308", "0.3", "1.7976931348623157e308"]:
        print(s, repr(atof(s)))
    var t = String("ab,cd")
    print(String(t[byte=1:4]), t.as_bytes()[2] == UInt8(ord(",")))

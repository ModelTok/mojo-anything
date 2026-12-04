from swarm_rt import *


def main() raises:
    var a = sw_json('{"b": [1, 2.5, {"$num": "NaN"}], "a": "x"}')
    var b = sw_json('{"a": "x", "b": [1.0, 2.5, {"$num": "NaN"}]}')
    print(sw_same(a, b), sw_write(a))
    var l = List[Tuple[String, Bool]]()
    l.append((String("e"), False))
    print(sw_write(sw_enc(l)), sw_write(sw_enc(UInt8(44))), sw_write(sw_null()), sw_feq(-0.0, 0.0))

# Runtime for the swarm benchmark's judge builds (evolve/swarm/judge.py): what replay stubs and
# drivers share. Test scaffolding only, never part of a port. Names start with sw_ (not _, which import * skips) so that no
# chunk's own names collide with them.

from emberjson import Array, Object, Value
from json import json_float, parse_json, write_json
from std.memory import bitcast
from std.utils.numerics import inf, isnan, nan


def sw_feq(a: Float64, b: Float64) -> Bool:
    """Floats agree: both NaN, or the same value with the same sign of zero."""
    if isnan(a) or isnan(b):
        return isnan(a) and isnan(b)
    if a == 0.0 and b == 0.0:
        return (bitcast[DType.uint64](a) >> 63) == (bitcast[DType.uint64](b) >> 63)
    return a == b


def sw_unmark(v: Value) raises -> Value:
    """A recorded value with its `$num` markers read back into floats."""
    if v.is_object():
        ref o = v.object()
        if len(o) == 1 and "$num" in o and o["$num"].is_string():
            var s = o["$num"].string()
            if s == "NaN":
                return Value(nan[DType.float64]())
            if s == "Infinity":
                return Value(inf[DType.float64]())
            if s == "-Infinity":
                return Value(-inf[DType.float64]())
            if s == "-0":
                return Value(-Float64(0.0))
        var out = Object()
        for kv in o.items():
            out[kv.key] = sw_unmark(kv.value)
        return Value(out^)
    if v.is_array():
        var out = Array()
        for item in v.array():
            out.append(sw_unmark(item))
        return Value(out^)
    return v.copy()


def sw_json(text: String) raises -> Value:
    """A recorded JSON value as the port would hold it."""
    return sw_unmark(parse_json(text))


def sw_num(v: Value) -> Float64:
    if v.is_float():
        return v.float()
    if v.is_int():
        return v.int().cast[DType.float64]()
    return v.uint().cast[DType.float64]()


def sw_same(a: Value, b: Value) raises -> Bool:
    """Structural equality: numbers by value (ints and floats alike), objects by key."""
    var an = a.is_float() or a.is_int() or a.is_uint()
    var bn = b.is_float() or b.is_int() or b.is_uint()
    if an or bn:
        return an and bn and sw_feq(sw_num(a), sw_num(b))
    if a.is_null() or b.is_null():
        return a.is_null() and b.is_null()
    if a.is_bool() or b.is_bool():
        return a.is_bool() and b.is_bool() and a.bool() == b.bool()
    if a.is_string() or b.is_string():
        return a.is_string() and b.is_string() and a.string() == b.string()
    if a.is_array() or b.is_array():
        if not (a.is_array() and b.is_array()) or len(a.array()) != len(b.array()):
            return False
        for i in range(len(a.array())):
            if not sw_same(a.array()[i], b.array()[i]):
                return False
        return True
    ref ao = a.object()
    ref bo = b.object()
    if len(ao) != len(bo):
        return False
    for kv in ao.items():
        if kv.key not in bo or not sw_same(kv.value, bo[kv.key]):
            return False
    return True


def sw_enc(x: Float64) -> Value:
    return json_float(x)


def sw_enc(x: Int) -> Value:
    return Value(Int64(x))


def sw_enc(x: Bool) -> Value:
    return Value(x)


def sw_enc(x: UInt8) -> Value:
    return Value(chr(Int(x)))


def sw_enc(x: String) -> Value:
    return Value(x)


def sw_enc(x: Value) -> Value:
    return x.copy()


def sw_enc(x: List[Tuple[String, Bool]]) -> Value:
    var a = Array()
    for t in x:
        var p = Array()
        p.append(Value(t[0]))
        p.append(Value(t[1]))
        a.append(Value(p^))
    return Value(a^)


def sw_enc(x: List[String]) -> Value:
    var a = Array()
    for s in x:
        a.append(Value(s))
    return Value(a^)


def sw_enc(x: List[Float64]) -> Value:
    var a = Array()
    for f in x:
        a.append(json_float(f))
    return Value(a^)


def sw_enc(x: Dict[String, String]) -> Value:
    var o = Object()
    for kv in x.items():
        o[kv.key] = Value(kv.value)
    return Value(o^)


# Recorded containers, decoded from JSON (judge.lit): Mojo has no literal for a List of Tuples.
def sw_dec_lts(v: Value) raises -> List[Tuple[String, Bool]]:
    var out = List[Tuple[String, Bool]]()
    for item in v.array():
        out.append((item.array()[0].string(), item.array()[1].bool()))
    return out^


def sw_dec_ls(v: Value) raises -> List[String]:
    var out = List[String]()
    for item in v.array():
        out.append(item.string())
    return out^


def sw_dec_lf(v: Value) raises -> List[Float64]:
    var out = List[Float64]()
    for item in v.array():
        out.append(sw_num(item))
    return out^


def sw_dec_dss(v: Value) raises -> Dict[String, String]:
    var out = Dict[String, String]()
    for kv in v.object().items():
        out[kv.key] = kv.value.string()
    return out^


def sw_null() -> Value:
    return Value(None)


def sw_write(v: Value) raises -> String:
    return write_json(v)

Rust to Mojo 1.2:
- `Option<T>` becomes `Optional[T]`; `Some(x)` is `x`; `None` is `None`; `?` on an Option becomes `if not x: return None`.
- `Result<T, E>` becomes a function that `raises` and returns T; `Err(e)` is `raise Error(...)`; `?` on a Result is a plain call inside a function that `raises`.
- `&str` and `String` become `String`; `i64`, `usize`, `i32` become `Int`; `f64` becomes `Float64`.
- `Vec<T>` becomes `List[T]`; `HashMap<K, V>` becomes `Dict[K, V]`.
- `match` becomes `if`/`elif`; `format!("a{x}")` becomes `"a" + String(x)`.
- `&mut` parameters become `mut` parameters.

Example. Rust:
pub struct Pair { pub key: String, pub value: i64 }
pub fn parse_pair(s: &str) -> Option<Pair> {
    let (k, v) = s.split_once('=')?;
    Some(Pair { key: k.trim().to_string(), value: v.trim().parse().ok()? })
}
pub fn parse_all(text: &str) -> Result<Vec<Pair>, String> {
    let mut out = Vec::new();
    for p in text.split(';').filter(|p| !p.is_empty()) {
        out.push(parse_pair(p).ok_or(format!("bad pair `{p}`"))?);
    }
    Ok(out)
}
pub fn totals(pairs: &[Pair]) -> HashMap<String, i64> {
    let mut d = HashMap::new();
    for p in pairs { *d.entry(p.key.clone()).or_insert(0) += p.value; }
    d
}
pub fn snake(name: &str) -> String {
    let mut out = String::new();
    for c in name.chars() {
        if c.is_uppercase() { if !out.is_empty() { out.push('_'); } out.extend(c.to_lowercase()); } else { out.push(c); }
    }
    out
}

Mojo 1.2:
struct Pair(Copyable, Movable):
    var key: String
    var value: Int

    def __init__(out self, key: String, value: Int):
        self.key = key
        self.value = value


def parse_pair(s: String) -> Optional[Pair]:
    var i = s.find("=")
    if i < 0:
        return None
    try:
        return Pair(String(s[byte=:i].strip()), atol(String(s[byte = i + 1 :].strip())))
    except:
        return None


def parse_all(text: String) raises -> List[Pair]:
    var out = List[Pair]()
    for part in text.split(";"):
        var p = String(part)
        if p.byte_length() == 0:
            continue
        var got = parse_pair(p)
        if not got:
            raise Error("bad pair `" + p + "`")
        out.append(got.value().copy())
    return out^


def totals(pairs: List[Pair]) -> Dict[String, Int]:
    var d = Dict[String, Int]()
    for p in pairs:
        d[p.key] = d.get(p.key, 0) + p.value
    return d^


def snake(name: String) -> String:
    var out = String()
    for c in name.codepoints():
        var s = String(c)
        if s != s.lower():
            if out.byte_length() > 0:
                out += "_"
            out += s.lower()
        else:
            out += s
    return out

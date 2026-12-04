def lookup_default(m: Dict[String, Int], key: String, dflt: Int) -> Int:
    if key in m:
        return m[key]
    return dflt

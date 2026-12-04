def lookup_default(m: Dict[String, Int], key: String, dflt: Int) -> Int:
    if key not in m:
        return dflt
    return m[key]

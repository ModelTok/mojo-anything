def lookup_default(m: Dict[String, Int], key: String, dflt: Int) -> Int:
    if key in m:
        try:
            return m[key]
        except:
            return dflt
    return dflt

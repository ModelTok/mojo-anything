def stock_after(items: List[String], counts: List[Int], ask: List[String]) raises -> Int:
    var stock: Dict[String, Int] = {}
    for i in range(items.len()):
        stock[items[i]] = counts[i]
    var missing: Int = 0
    for a in ask:
        var val = stock.get(a, 0)
        if val == 0:
            missing += 1
        else:
            stock[a] = val - 1
    return missing * 1000 + stock.len()

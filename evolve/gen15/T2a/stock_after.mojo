def stock_after(items: List[String], counts: List[Int], ask: List[String]) raises -> Int:
    var stock: Dict[String, Int] = Dict[String, Int]()
    for i in range(len(items)):
        stock[items[i]] = counts[i]
    var missing: Int = 0
    for a in ask:
        if a not in stock:
            stock[a] = 0
        if stock[a] == 0:
            missing += 1
        else:
            stock[a] -= 1
    return missing * 1000 + len(stock)

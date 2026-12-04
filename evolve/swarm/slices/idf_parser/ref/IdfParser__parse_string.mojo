def parse_string(mut self, idf: String, mut index: Int) raises -> String:
    self.eat_whitespace(idf, index)

    var b = idf.as_bytes()
    var start = index
    var stop = index
    while True:
        if index == self.idf_size:
            break
        var c = b[index]
        IdfParser.increment_both_index(index, self.index_into_cur_line)
        if c == 44 or c == 59 or c == 33:  # , ; !
            IdfParser.decrement_both_index(index, self.index_into_cur_line)
            break
        stop = index

    return IdfParser.rtrim(String(idf[byte=start:stop]))

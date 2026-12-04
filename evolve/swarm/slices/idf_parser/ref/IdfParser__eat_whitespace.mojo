def eat_whitespace(mut self, idf: String, mut index: Int) raises:
    var b = idf.as_bytes()
    while index < self.idf_size:
        var c = b[index]
        if c == 32 or c == 13 or c == 9:
            IdfParser.increment_both_index(index, self.index_into_cur_line)
            continue
        if c == 10:
            IdfParser.increment_both_index(index, self.cur_line_num)
            self.beginning_of_line_index = index
            self.index_into_cur_line = 0
            continue
        return

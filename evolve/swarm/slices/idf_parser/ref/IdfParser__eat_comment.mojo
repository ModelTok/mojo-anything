def eat_comment(mut self, idf: String, mut index: Int) raises:
    var b = idf.as_bytes()
    while True:
        if index == self.idf_size:
            break
        if b[index] == 10:
            IdfParser.increment_both_index(index, self.cur_line_num)
            self.index_into_cur_line = 0
            self.beginning_of_line_index = index
            break
        IdfParser.increment_both_index(index, self.index_into_cur_line)

from emberjson import Array, Object, Value

def next_token(mut self, csv: String, mut index: Int) raises -> Token:
    self.eat_whitespace(csv, index)
    if index == self.csv_size:
        return Token.FILE_END
    var c = csv.as_bytes()[index]
    if c == self.delimiter:
        CsvParser.increment_both_index(index, self.index_into_cur_line)
        return Token.DELIMITER
    if c == 10:
        CsvParser.increment_both_index(index, self.cur_line_num)
        self.beginning_of_line_index = index
        self.index_into_cur_line = 0
        return Token.LINE_END
    CsvParser.increment_both_index(index, self.index_into_cur_line)
    return Token.VALUE

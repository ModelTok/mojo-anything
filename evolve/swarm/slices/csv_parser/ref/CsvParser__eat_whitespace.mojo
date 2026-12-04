def eat_whitespace(mut self, csv: String, mut index: Int) raises:
    var b = csv.as_bytes()
    while index < self.csv_size:
        var c = b[index]
        if (self.delimiter != 32 and c == 32) or (self.delimiter != 9 and c == 9) or c == 13:
            CsvParser.increment_both_index(index, self.index_into_cur_line)
            continue
        return

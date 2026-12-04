from emberjson import Array, Object, Value

def eat_whitespace(mut self, csv: String, mut index: Int) raises:
    var bytes = csv.as_bytes()
    while index < self.csv_size:
        var b = bytes[index]
        if (self.delimiter != 32 and b == 32) or (self.delimiter != 9 and b == 9) or b == 13:
            CsvParser.increment_both_index(index, self.index_into_cur_line)
            continue
        return

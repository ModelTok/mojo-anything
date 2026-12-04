def parse_csv(mut self, csv: String, mut index: Int) raises -> Value:
    var root = Object()
    root["header"] = Array()
    root["values"] = Array()
    var check_first_row = True
    var has_header = self.rows_to_skip == 1
    if self.csv_size > 3:
        if csv.as_bytes()[0] == 0xEF and csv.as_bytes()[1] == 0xBB and csv.as_bytes()[2] == 0xBF:
            index += 3
            self.index_into_cur_line += 3
    if self.rows_to_skip > 1:
        self.skip_rows(csv, index)
    while True:
        if index == self.csv_size:
            break
        if check_first_row:
            if has_header:
                var h = root["header"]
                self.parse_header(csv, index, h)
                root["header"] = h^
            var num_columns = self.find_number_columns(csv, index)
            check_first_row = False
            var cols = root["values"]
            for _ in range(num_columns):
                cols.append(Array())
            root["values"] = cols^
            continue
        var cols2 = root["values"]
        self.parse_line(csv, index, cols2)
        root["values"] = cols2^
        if not self.success:
            break
    return root^

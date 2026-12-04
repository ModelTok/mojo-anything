def parse_csv(mut self, csv: String, mut index: Int) raises -> Value:
    var root = Object()
    var header = Array()
    var columns = Array()
    root["header"] = header
    root["values"] = columns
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
                self.parse_header(csv, index, root["header"])
            var num_columns = self.find_number_columns(csv, index)
            check_first_row = False
            for _ in range(num_columns):
                root["values"].append(Array())
            continue
        self.parse_line(csv, index, root["values"])
        if not self.success:
            break
    return root

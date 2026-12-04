def parse_csv(mut self, csv: String, mut index: Int) raises -> Value:
    var header = Value(Array())
    var columns = Value(Array())
    var check_first_row = True
    var has_header = self.rows_to_skip == 1

    if self.csv_size > 3:
        # UTF-8 Byte Order Mark
        var b = csv.as_bytes()
        if b[0] == 0xEF and b[1] == 0xBB and b[2] == 0xBF:
            index += 3
            self.index_into_cur_line += 3

    if self.rows_to_skip > 1:
        self.skip_rows(csv, index)

    while True:
        if index == self.csv_size:
            break
        if check_first_row:
            # Parse the header first, it could have an extra '()' for shading in 22.2.0 and below
            if has_header:
                self.parse_header(csv, index, header)
            var num_columns = self.find_number_columns(csv, index)
            check_first_row = False
            for _ in range(num_columns):
                columns.array().append(Value(Array()))
            continue

        self.parse_line(csv, index, columns)
        if not self.success:
            break  # Bail early

    var root = Object()
    root["header"] = header^
    root["values"] = columns^
    return Value(root^)

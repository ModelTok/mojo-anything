from emberjson import Array, Object, Value

def parse_csv(mut self, csv: String, mut index: Int) raises -> Value:
    var root = Object()
    root["header"] = Array()
    root["values"] = Array()
    var check_first_row = True
    var has_header = self.rows_to_skip == 1
    if self.csv_size > 3:
        if String(csv[byte=0:1]) == "\xEF" and String(csv[byte=1:2]) == "\xBB" and String(csv[byte=2:3]) == "\xBF":
            index += 3
            self.index_into_cur_line += 3
    if self.rows_to_skip > 1:
        self.skip_rows(csv, index)
    var header = root["header"]
    var columns = root["values"]
    while True:
        if index == self.csv_size:
            break
        if check_first_row:
            if has_header:
                self.parse_header(csv, index, header)
            var num_columns = self.find_number_columns(csv, index)
            check_first_row = False
            for _ in range(num_columns):
                columns.append(Array())
            continue
        self.parse_line(csv, index, columns)
        if not self.success:
            break
    return root

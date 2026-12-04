def parse_line(mut self, csv: String, mut index: Int, mut columns: Value) raises:
    var token: Token
    var column_num = 0
    var parsed_values = 0
    var num_columns = len(columns)
    var has_extra_columns = False
    var this_cur_line_num = self.cur_line_num
    var this_beginning_of_line_index = self.beginning_of_line_index

    def get_current_line[csv: String](this_beginning_of_line_index: Int) -> String:
        var found_index = csv.find("\r")
        var found_n = csv.find("\n")
        if found_n != -1 and (found_index == -1 or found_n < found_index):
            found_index = found_n
        if found_index != -1 and found_index >= this_beginning_of_line_index:
            return String(csv[byte=this_beginning_of_line_index:found_index])
        return String()

    while True:
        token = self.look_ahead(csv, index)
        if token == Token.LINE_END or token == Token.FILE_END:
            if has_extra_columns:
                self.warnings_.append(("CsvParser - Line " + String(this_cur_line_num) + " - Expected " + String(num_columns) + " columns, got " + String(parsed_values) + ". Ignored extra columns. Error in following line.", False))
                self.warnings_.append((get_current_line[csv](this_beginning_of_line_index), True))
            elif parsed_values != num_columns:
                var found_index = csv.find("\r")
                var found_n = csv.find("\n")
                if found_n != -1 and (found_index == -1 or found_n < found_index):
                    found_index = found_n
                var line = String()
                if found_index != -1 and found_index >= this_beginning_of_line_index:
                    line = String(csv[byte=this_beginning_of_line_index:found_index])
                var last_line = False
                if token == Token.FILE_END or found_index + 1 == self.csv_size or found_index + 2 == self.csv_size:
                    last_line = True
                if line.byte_length() != 0 or not last_line:
                    self.success = False
                    self.errors_.append(("CsvParser - Line " + String(this_cur_line_num) + " - Expected " + String(num_columns) + " columns, got " + String(parsed_values) + ". Error in following line.", False))
                    self.errors_.append((line, True))
            _ = self.next_token(csv, index)
            return
        if token == Token.DELIMITER:
            _ = self.next_token(csv, index)
            token = self.look_ahead(csv, index)
            if token == Token.DELIMITER:
                var next_col = column_num + 1
                if next_col < num_columns:
                    columns[next_col].append(Value())
                    self.warnings_.append(("CsvParser - Line " + String(this_cur_line_num) + " Column " + String(next_col + 1) + " - Blank value found, setting to null. Error in following line.", False))
                    self.warnings_.append((get_current_line[csv](this_beginning_of_line_index), True))
                else:
                    has_extra_columns = True
                parsed_values += 1
            column_num += 1
        else:
            if column_num < num_columns:
                columns[column_num].append(self.parse_value(csv, index))
            else:
                _ = self.parse_value(csv, index)
                has_extra_columns = True
            parsed_values += 1

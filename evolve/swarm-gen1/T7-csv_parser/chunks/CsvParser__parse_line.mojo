def parse_line(mut self, csv: String, mut index: Int, mut columns: Value) raises:
    var token: Token
    var column_num = 0
    var parsed_values = 0
    var num_columns = len(columns)
    var has_extra_columns = False
    var this_cur_line_num = self.cur_line_num
    var this_beginning_of_line_index = self.beginning_of_line_index
    while True:
        token = self.look_ahead(csv, index)
        if token == Token.LINE_END or token == Token.FILE_END:
            if has_extra_columns:
                self.warnings_.append(("CsvParser - Line " + String(this_cur_line_num) + " - Expected " + String(num_columns) + " columns, got " + String(parsed_values) + ". Ignored extra columns. Error in following line.", False))
                var fi = csv.find("\r", this_beginning_of_line_index)
                var f2 = csv.find("\n", this_beginning_of_line_index)
                if fi == -1 or (f2 != -1 and f2 < fi):
                    fi = f2
                var ln = String()
                if fi != -1:
                    ln = String(csv[byte=this_beginning_of_line_index:fi])
                self.warnings_.append((ln, True))
            elif parsed_values != num_columns:
                var found_index = csv.find("\r", this_beginning_of_line_index)
                var f2 = csv.find("\n", this_beginning_of_line_index)
                if found_index == -1 or (f2 != -1 and f2 < found_index):
                    found_index = f2
                var line = String()
                if found_index != -1:
                    line = String(csv[byte=this_beginning_of_line_index:found_index])
                var last_line = False
                if token == Token.FILE_END or (found_index + 1 == self.csv_size) or (found_index + 2 == self.csv_size):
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
                    var fi = csv.find("\r", this_beginning_of_line_index)
                    var f2 = csv.find("\n", this_beginning_of_line_index)
                    if fi == -1 or (f2 != -1 and f2 < fi):
                        fi = f2
                    var ln = String()
                    if fi != -1:
                        ln = String(csv[byte=this_beginning_of_line_index:fi])
                    self.warnings_.append((ln, True))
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

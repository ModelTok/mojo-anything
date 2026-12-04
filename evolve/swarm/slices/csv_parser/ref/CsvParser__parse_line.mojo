def parse_line(mut self, csv: String, mut index: Int, mut columns: Value) raises:
    var column_num = 0
    var parsed_values = 0
    var num_columns = len(columns.array())  # Csv isn't empty, so we know it's at least 1

    var has_extra_columns = False

    var this_cur_line_num = self.cur_line_num
    var this_beginning_of_line_index = self.beginning_of_line_index
    var csv_size = self.csv_size

    # csv.find_first_of("\r\n", this_beginning_of_line_index), with -1 for npos
    def find_line_end() {imm csv, imm this_beginning_of_line_index} -> Int:
        var b = csv.as_bytes()
        var i = this_beginning_of_line_index
        while i < len(b):
            if b[i] == 13 or b[i] == 10:
                return i
            i += 1
        return -1

    def get_current_line() {imm csv, imm this_beginning_of_line_index, imm find_line_end} -> String:
        var found_index = find_line_end()
        if found_index != -1:
            return String(csv[byte=this_beginning_of_line_index:found_index])
        return String("")

    while True:
        var token = self.look_ahead(csv, index)
        if token == Token.LINE_END or token == Token.FILE_END:
            if has_extra_columns:
                self.warnings_.append(
                    (
                        "CsvParser - Line "
                        + String(this_cur_line_num)
                        + " - Expected "
                        + String(num_columns)
                        + " columns, got "
                        + String(parsed_values)
                        + ". Ignored extra columns. Error in following line.",
                        False,
                    )
                )
                self.warnings_.append((get_current_line(), True))
            elif parsed_values != num_columns:
                var found_index = find_line_end()
                var line = String("")
                if found_index != -1:
                    line = String(csv[byte=this_beginning_of_line_index:found_index])

                # Determine if we're at the end of the file. npos + 1 and npos + 2 wrap to 0 and
                # 1 in the C++, which -1 + 1 and -1 + 2 match.
                var last_line = False
                if token == Token.FILE_END or (found_index + 1 == csv_size) or (found_index + 2 == csv_size):
                    last_line = True

                # If we're at the end of a file and the line is blank, ignore the line.
                if len(line.as_bytes()) != 0 or not last_line:
                    self.success = False
                    self.errors_.append(
                        (
                            "CsvParser - Line "
                            + String(this_cur_line_num)
                            + " - Expected "
                            + String(num_columns)
                            + " columns, got "
                            + String(parsed_values)
                            + ". Error in following line.",
                            False,
                        )
                    )
                    self.errors_.append((line, True))
            _ = self.next_token(csv, index)
            return
        if token == Token.DELIMITER:
            _ = self.next_token(csv, index)
            token = self.look_ahead(csv, index)
            if token == Token.DELIMITER:
                # Two delimiters in a row means a blank value
                var next_col = column_num + 1
                if next_col < num_columns:
                    columns.array()[next_col].array().append(Value(None))
                    self.warnings_.append(
                        (
                            "CsvParser - Line "
                            + String(this_cur_line_num)
                            + " Column "
                            + String(next_col + 1)
                            + " - Blank value found, setting to null. Error in following line.",
                            False,
                        )
                    )
                    self.warnings_.append((get_current_line(), True))
                else:
                    has_extra_columns = True
                parsed_values += 1
            column_num += 1
        else:
            if column_num < num_columns:
                var v = self.parse_value(csv, index)
                columns.array()[column_num].array().append(v^)
            else:
                # Just parse and ignore the value
                _ = self.parse_value(csv, index)
                has_extra_columns = True
            parsed_values += 1

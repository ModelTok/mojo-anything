from emberjson import Array, Object, Value

def find_number_columns(mut self, csv: String, mut index: Int) raises -> Int:
    var token: Token
    var prev_token: Token = Token.NONE
    var num_columns = 0
    var save_index = index
    var save_line_num = self.cur_line_num
    var save_line_index = self.index_into_cur_line
    var save_beginning_of_line_index = self.beginning_of_line_index
    while True:
        token = self.next_token(csv, save_index)
        if token == Token.FILE_END:
            break
        if token == Token.DELIMITER:
            num_columns += 1
        elif token == Token.LINE_END:
            if prev_token != Token.DELIMITER:
                num_columns += 1
            break
        prev_token = token
    self.cur_line_num = save_line_num
    self.index_into_cur_line = save_line_index
    self.beginning_of_line_index = save_beginning_of_line_index
    return num_columns

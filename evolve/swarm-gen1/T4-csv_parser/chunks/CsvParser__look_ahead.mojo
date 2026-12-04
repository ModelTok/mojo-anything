from emberjson import Array, Object, Value

def look_ahead(mut self, csv: String, index: Int) raises -> Token:
    var save_index = index
    var save_line_num = self.cur_line_num
    var save_line_index = self.index_into_cur_line
    var save_beginning_of_line_index = self.beginning_of_line_index
    var token = self.next_token(csv, save_index)
    self.cur_line_num = save_line_num
    self.index_into_cur_line = save_line_index
    self.beginning_of_line_index = save_beginning_of_line_index
    return token^

def look_ahead(mut self, idf: String, index: Int) raises -> Token:
    # Restores the line number and the index into the line, not the beginning of the line.
    var save_index = index
    var save_line_num = self.cur_line_num
    var save_line_index = self.index_into_cur_line
    var token = self.next_token(idf, save_index)
    self.cur_line_num = save_line_num
    self.index_into_cur_line = save_line_index
    return token

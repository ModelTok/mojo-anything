def next_limited_token(mut self, idf: String, mut index: Int) raises -> Token:
    if index == self.idf_size:
        return Token.END

    var c = idf.as_bytes()[index]
    IdfParser.increment_both_index(index, self.index_into_cur_line)
    if c == 33:  # '!'
        return Token.EXCLAMATION
    if c == 44:  # ','
        return Token.COMMA
    if c == 59:  # ';'
        return Token.SEMICOLON
    return Token.NONE

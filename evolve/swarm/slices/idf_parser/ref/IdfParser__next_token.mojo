def next_token(mut self, idf: String, mut index: Int) raises -> Token:
    self.eat_whitespace(idf, index)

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
    if c == 46 or c == 45 or c == 43 or (c >= 48 and c <= 57):  # . - + 0-9
        return Token.NUMBER
    return Token.STRING

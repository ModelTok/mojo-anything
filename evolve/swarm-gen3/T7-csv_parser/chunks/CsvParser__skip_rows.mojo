from emberjson import Array, Object, Value

def skip_rows(mut self, csv: String, mut index: Int) raises:
    var token: Token
    var rows_skipped = 0
    while True:
        token = self.next_token(csv, index)
        if token == Token.FILE_END:
            break
        if token == Token.LINE_END:
            rows_skipped += 1
            if rows_skipped == self.rows_to_skip:
                break

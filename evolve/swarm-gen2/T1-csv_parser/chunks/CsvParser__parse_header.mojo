from emberjson import Array, Object, Value

def parse_header(mut self, csv: String, mut index: Int, mut header: Value) raises:
    while True:
        var token = self.look_ahead(csv, index)
        if token == Token.LINE_END or token == Token.FILE_END:
            _ = self.next_token(csv, index)
            return
        if token == Token.DELIMITER:
            _ = self.next_token(csv, index)
        else:
            header.append(self.parse_value(csv, index))

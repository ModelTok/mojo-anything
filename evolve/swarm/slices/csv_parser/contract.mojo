from emberjson import Array, Object, Value

@fieldwise_init
struct Token(Copyable, Movable, Equatable, ImplicitlyCopyable):
    """C++ enum CsvParser::Token."""
    var value: Int
    comptime NONE = Token(0)
    comptime FILE_END = Token(1)
    comptime DELIMITER = Token(2)
    comptime LINE_END = Token(3)
    comptime VALUE = Token(4)
    comptime Num = Token(5)

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value

    def __ne__(self, other: Self) -> Bool:
        return self.value != other.value

struct CsvParser(Copyable, Movable):
    """C++ CsvParser."""
    var success: Bool
    var cur_line_num: Int
    var index_into_cur_line: Int
    var beginning_of_line_index: Int
    var csv_size: Int
    var delimiter: UInt8
    var rows_to_skip: Int
    var errors_: List[Tuple[String, Bool]]
    var warnings_: List[Tuple[String, Bool]]

    def __init__(out self):
        self.success = False
        self.cur_line_num = 1
        self.index_into_cur_line = 0
        self.beginning_of_line_index = 0
        self.csv_size = 0
        self.delimiter = 44
        self.rows_to_skip = 0
        self.errors_ = List[Tuple[String, Bool]]()
        self.warnings_ = List[Tuple[String, Bool]]()

    def errors(mut self) raises -> List[Tuple[String, Bool]]:
        raise Error("not ported: CsvParser::errors")


    def hasErrors(mut self) raises -> Bool:
        raise Error("not ported: CsvParser::hasErrors")


    def warnings(mut self) raises -> List[Tuple[String, Bool]]:
        raise Error("not ported: CsvParser::warnings")


    def hasWarnings(mut self) raises -> Bool:
        raise Error("not ported: CsvParser::hasWarnings")


    def decode(mut self, csv: String, t_delimiter: UInt8, t_rows_to_skip: Int) raises -> Value:
        raise Error("not ported: CsvParser::decode")


    def skip_rows(mut self, csv: String, mut index: Int) raises:
        raise Error("not ported: CsvParser::skip_rows")


    def find_number_columns(mut self, csv: String, mut index: Int) raises -> Int:
        raise Error("not ported: CsvParser::find_number_columns")


    def parse_csv(mut self, csv: String, mut index: Int) raises -> Value:
        raise Error("not ported: CsvParser::parse_csv")


    def parse_header(mut self, csv: String, mut index: Int, mut header: Value) raises:
        raise Error("not ported: CsvParser::parse_header")


    def parse_line(mut self, csv: String, mut index: Int, mut columns: Value) raises:
        raise Error("not ported: CsvParser::parse_line")


    def parse_value(mut self, csv: String, mut index: Int) raises -> Value:
        raise Error("not ported: CsvParser::parse_value")


    def look_ahead(mut self, csv: String, index: Int) raises -> Token:
        raise Error("not ported: CsvParser::look_ahead")


    def next_token(mut self, csv: String, mut index: Int) raises -> Token:
        raise Error("not ported: CsvParser::next_token")


    @staticmethod
    def rtrim(str: String) raises -> String:
        raise Error("not ported: CsvParser::rtrim")


    @staticmethod
    def increment_both_index(mut index: Int, mut line_index: Int) raises:
        raise Error("not ported: CsvParser::increment_both_index")


    @staticmethod
    def decrement_both_index(mut index: Int, mut line_index: Int) raises:
        raise Error("not ported: CsvParser::decrement_both_index")


    def eat_whitespace(mut self, csv: String, mut index: Int) raises:
        raise Error("not ported: CsvParser::eat_whitespace")

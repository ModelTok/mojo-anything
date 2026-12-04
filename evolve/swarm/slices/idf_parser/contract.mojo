from emberjson import Array, Object, Value

@fieldwise_init
struct Token(Copyable, Movable, Equatable, ImplicitlyCopyable):
    """C++ enum IdfParser::Token."""
    var value: Int
    comptime NONE = Token(0)
    comptime END = Token(1)
    comptime EXCLAMATION = Token(2)
    comptime COMMA = Token(3)
    comptime SEMICOLON = Token(4)
    comptime STRING = Token(5)
    comptime NUMBER = Token(6)
    comptime INTEGER = Token(7)

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value

    def __ne__(self, other: Self) -> Bool:
        return self.value != other.value

struct IdfParser(Copyable, Movable):
    """C++ IdfParser."""
    var cur_line_num: Int
    var index_into_cur_line: Int
    var beginning_of_line_index: Int
    var idf_size: Int
    var objectTypeMap: Dict[String, String]
    var errors_: List[String]
    var warnings_: List[String]

    def __init__(out self):
        self.cur_line_num = 1
        self.index_into_cur_line = 0
        self.beginning_of_line_index = 0
        self.idf_size = 0
        self.objectTypeMap = Dict[String, String]()
        self.errors_ = List[String]()
        self.warnings_ = List[String]()

    def decode(mut self, idf: String, schema: Value) raises -> Value:
        raise Error("not ported: IdfParser::decode~1")


    def decode(mut self, idf: String, schema: Value, mut success: Bool) raises -> Value:
        raise Error("not ported: IdfParser::decode~2")


    def decode(mut self, idf: String, _idf_size: Int, schema: Value) raises -> Value:
        raise Error("not ported: IdfParser::decode~3")


    def decode(mut self, idf: String, _idf_size: Int, schema: Value, mut success: Bool) raises -> Value:
        raise Error("not ported: IdfParser::decode~4")


    def normalizeObjectType(mut self, objectType: String) raises -> String:
        raise Error("not ported: IdfParser::normalizeObjectType")


    def errors(mut self) raises -> List[String]:
        raise Error("not ported: IdfParser::errors")


    def warnings(mut self) raises -> List[String]:
        raise Error("not ported: IdfParser::warnings")


    def hasErrors(mut self) raises -> Bool:
        raise Error("not ported: IdfParser::hasErrors")


    def parse_idf(mut self, idf: String, mut index: Int, mut success: Bool, schema: Value) raises -> Value:
        raise Error("not ported: IdfParser::parse_idf")


    def parse_object(mut self, idf: String, mut index: Int, mut success: Bool, legacy_idd: Value, schema_obj_loc: Value, idfObjectCount: Int) raises -> Value:
        raise Error("not ported: IdfParser::parse_object")


    def parse_number(mut self, idf: String, mut index: Int) raises -> Value:
        raise Error("not ported: IdfParser::parse_number")


    def parse_integer(mut self, idf: String, mut index: Int) raises -> Value:
        raise Error("not ported: IdfParser::parse_integer")


    def parse_value(mut self, idf: String, mut index: Int, mut success: Bool, field_loc: Value) raises -> Value:
        raise Error("not ported: IdfParser::parse_value")


    def parse_string(mut self, idf: String, mut index: Int) raises -> String:
        raise Error("not ported: IdfParser::parse_string")


    @staticmethod
    def increment_both_index(mut index: Int, mut line_index: Int) raises:
        raise Error("not ported: IdfParser::increment_both_index")


    @staticmethod
    def decrement_both_index(mut index: Int, mut line_index: Int) raises:
        raise Error("not ported: IdfParser::decrement_both_index")


    def eat_whitespace(mut self, idf: String, mut index: Int) raises:
        raise Error("not ported: IdfParser::eat_whitespace")


    def eat_comment(mut self, idf: String, mut index: Int) raises:
        raise Error("not ported: IdfParser::eat_comment")


    def look_ahead(mut self, idf: String, index: Int) raises -> Token:
        raise Error("not ported: IdfParser::look_ahead")


    def next_token(mut self, idf: String, mut index: Int) raises -> Token:
        raise Error("not ported: IdfParser::next_token")


    def next_limited_token(mut self, idf: String, mut index: Int) raises -> Token:
        raise Error("not ported: IdfParser::next_limited_token")


    @staticmethod
    def rtrim(str: String) raises -> String:
        raise Error("not ported: IdfParser::rtrim")


    @staticmethod
    def convertToUpper(str: String) raises -> String:
        raise Error("not ported: IdfParser::convertToUpper")


def icompare(a: String, b: String) -> Bool:
    """IdfParser.cc's file-level icompare lambda (given, as it is no function of the slice): equal
    ignoring ASCII case, as ::tolower does in the C locale."""
    var x = a.as_bytes()
    var y = b.as_bytes()
    if len(x) != len(y):
        return False
    for i in range(len(x)):
        var c = x[i]
        var d = y[i]
        if c >= 65 and c <= 90:
            c += 32
        if d >= 65 and d <= 90:
            d += 32
        if c != d:
            return False
    return True

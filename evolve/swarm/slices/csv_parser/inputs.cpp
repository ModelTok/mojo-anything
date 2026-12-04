// Drives CsvParser for recording: the four CSVs of tst/EnergyPlus/unit/CsvParser.unit.cc, plus
// the cases they skip: a byte-order mark, no header, rows to skip, tab, space and semicolon
// delimiters, CRLF endings, a missing final newline, a trailing blank line, a trailing delimiter,
// signs, exponents, text, numbers followed by text or spaces, and an empty input. The private
// helpers nothing else reaches (decrement_both_index) are called through the fixture the unit
// tests use, which CsvParser befriends.
#include <EnergyPlus/InputProcessing/CsvParser.hh>

#include <string>
#include <vector>

namespace EnergyPlus {
class InputProcessorFixture
{
public:
    static void run();
};

void InputProcessorFixture::run()
{
    struct In
    {
        std::string csv;
        char delim;
        int skip;
    };
    std::vector<In> ins = {
        {"Hour,Value1,Value2\n0,0.1,0.01\n1,0.2,0.02\n", ',', 1},
        {"Hour,Value1,Value2\n0,0.1,0.01\n1,0.02\n", ',', 1},
        {"Hour,Value1,Value2\n0,0.1,0.01\n1,,0.02\n", ',', 1},
        {"Hour,Value1,Value2\n0,0.1,0.01\n1,0.2,0.02,0.33\n", ',', 1},
        {"\xEF\xBB\xBF" "a,b\n1,2\n", ',', 1},
        {"1,2,3\n4,5,6\n", ',', 0},
        {"title line\nsecond title\nA,B\n7,8\n9,10\n", ',', 3},
        {"t\na,b\n1,2\n", ',', 2},
        {"only one line\n", ',', 3},
        {"t1\nt2\nt3\nh1,h2\n5,6\n", ',', 4},
        {"x\ty\n1.5\t-2\n+3\t4e2\n", '\t', 1},
        {"x y\n1 2\n3 4\n", ' ', 1},
        {"p;q\n1,5;2\n3;abc\n", ';', 1},
        {"a,b\r\n1,2\r\n3,4\r\n", ',', 1},
        {"a,b\n1,2\n3,4", ',', 1},
        {"a,b\n1,2\n\n", ',', 1},
        {"a,b,\n1,2,\n3,4,\n", ',', 1},
        {"v,w\n1.5abc,  text  \n2.5   ,-0\n1e400,inf\n.5,-.25e-3\n", ',', 1},
        {"v\n  42  \nnan\n-\n+\n", ',', 1},
        {"a,b\n1,,\n,,\n", ',', 1},
        {"a,b\n1,2\n3\n", ',', 1},
        {"", ',', 1},
    };
    for (auto const &in : ins) {
        CsvParser p;
        p.decode(in.csv, in.delim, in.skip);
        p.errors();
        p.warnings();
        p.hasErrors();
        p.hasWarnings();
    }
    for (std::string_view s : {"abc  ", "\t x \t", "   ", "", "a b"})
        CsvParser::rtrim(s);
    size_t i = 5, j = 4; // not below zero: the contract maps size_t to Int, without its wrap-around
    for (int k = 0; k < 3; ++k)
        CsvParser::decrement_both_index(i, j);
}
} // namespace EnergyPlus

int main()
{
    EnergyPlus::InputProcessorFixture::run();
    return 0;
}

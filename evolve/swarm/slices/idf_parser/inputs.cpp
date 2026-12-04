// Drives IdfParser for recording: one IDF of every object type in schema.json (written by
// make_schema.py from the generated epJSON schema), with comments, CRLF and tab layout,
// extensible groups (vertices, Schedule:Compact data) cut short and left blank, enum values in
// another case, Autocalculate and Autosize, and numbers as signs, exponents, out of range, text,
// trailing spaces and fractions in integer fields; plus the error paths: a byte-order mark, an
// unknown object type, an extraneous comma, too many fields, duplicate names, a missing final
// semicolon, an empty input, and an idf_size shorter than the text. All four decode overloads
// are called. The helpers nothing reaches (next_limited_token) are called through the fixture
// the unit tests use, which IdfParser befriends.
#include <EnergyPlus/InputProcessing/IdfParser.hh>

#include <fstream>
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
    std::ifstream f("schema.json");
    nlohmann::json const schema = nlohmann::json::parse(f);

    std::string const full = "\xEF\xBB\xBF"
                             "Version,25.2;\n"
                             "SimulationControl,yes,NO,No,Yes,yes,No,1;\n"
                             "  Building,\n"
                             "    Ref Bldg Medium Office,  !- Name\n"
                             "    0.0000,                  !- North Axis {deg}\n"
                             "    CITY,                    !- Terrain\n"
                             "    +0.0400,                 !- Loads Convergence Tolerance Value\n"
                             "    2e-1,                    !- Temperature Convergence Tolerance Value {deltaC}\n"
                             "    fullinteriorandexterior, !- Solar Distribution\n"
                             "    25.6,                    !- Maximum Number of Warmup Days\n"
                             "    6  ;  \n"
                             "Timestep,4;\r\n"
                             "GlobalGeometryRules,UpperLeftCorner,Counterclockwise,Relative;\r\n"
                             "! a comment line\n"
                             "ScheduleTypeLimits,Fraction,0,1,CONTINUOUS;\n"
                             "Schedule:Constant,OnSch,,1.0;\n"
                             "Schedule:Constant,Aula people sched,,-.5;\n"
                             "Schedule:Compact,\n"
                             "  Occ,\t\t!- Name\n"
                             "  Fraction,\n"
                             "  Through: 12/31,\n"
                             "  For: AllDays,\n"
                             "  Until: 24:00,0.5;\n"
                             "Material,Brick,Rough,0.1,0.89,1920,790,0.9,0.7,0.7;\n"
                             "Construction,Wall,Brick,autosize;\n"
                             "Zone,Z1,0,0,0,0,1,1,autocalculate,1e400,12.5   ,TARP;\n"
                             "zone,Z2,  -3.5  ,1x,,+,2147483648,abc,3.5,AutoCalculate;\n"
                             "BuildingSurface:Detailed,W1,wall,Wall,Z1,,Outdoors,,SunExposed,WindExposed,0.5,4,\n"
                             "  0,0,3,  !- vertex 1\n"
                             "  0,0,0,\n"
                             "  10,,0,\n"
                             "  10,0;\n"
                             "BuildingSurface:Detailed,W2,Floor,Wall,Z2,,Ground,,NoSun,NoWind,autocalculate,autocalculate,1,2,3;\n"
                             "Output:Variable,*,Zone Mean Air Temperature,hourly;\n"
                             "Output:Variable,,Site Outdoor Air Drybulb Temperature,TIMESTEP,OnSch;\n"
                             "Zone,Z1,90;\n";
    std::vector<std::string> const idfs = {
        full,
        "Version,25.2;\nNotAnObject,1,2;\nTimestep,6;\n",
        ",Version,25.2;\n",
        "Version,25.2;\nTimestep,4,5;\nTimestep,3;\n",
        "Version,25.2;\nTimestep,4",
        "Version,25.2;;\n  ;Timestep , 12 ;\n",
        "Version,25.2;\nZone,;\nZone,;\nSchedule:Constant,S,,abc;\n",
        "Version,25.2;\nMaterial,M,Smooth,0.1,1,1,1,0.9,0.7,0.7,0.9,0.7,0.7,1;\n",
        "Version,25.2;\nTimestep,-7;\nSimulationControl,,,,,,,2.4e1;\n",
        "!only a comment",
        "",
    };
    for (auto const &idf : idfs) {
        IdfParser p;
        p.decode(idf, schema);
        p.errors();
        p.warnings();
        p.hasErrors();
        p.normalizeObjectType("ZONE");
        p.normalizeObjectType("output:variable");
        p.normalizeObjectType("nothing");
        p.normalizeObjectType("");
    }
    {
        IdfParser p;
        bool ok = true;
        for (int k : {3, 5, 9})
            p.decode(idfs[k], schema, ok);
        p.decode(full, 60, schema);
        p.decode(idfs[6], 20, schema);
        p.decode(idfs[1], 0, schema);
        p.decode(full, full.size() - 12, schema, ok);
        p.decode("", 0, schema, ok);
    }
    {
        IdfParser p;
        std::string const s = ", ; ! x\n";
        p.idf_size = s.size();
        for (size_t i = 0; i <= s.size(); ++i) {
            size_t k = i;
            p.next_limited_token(s, k);
        }
    }
    for (std::string_view s : {std::string_view("abc  "), std::string_view("\t x \t"), std::string_view("   "), std::string_view(""),
                               std::string_view("a b\0\0", 5)})
        IdfParser::rtrim(s);
    size_t i = 5, j = 4; // not below zero: the contract maps size_t to Int, without its wrap-around
    for (int k = 0; k < 3; ++k)
        IdfParser::decrement_both_index(i, j);
    IdfParser::convertToUpper("mixed Case 1!");
}
} // namespace EnergyPlus

int main()
{
    EnergyPlus::InputProcessorFixture::run();
    return 0;
}

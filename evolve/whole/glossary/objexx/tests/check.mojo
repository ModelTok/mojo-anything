# Minimal EXPECT_* support for the ported ObjexxFCL unit tests (test helper, not library).
from std.os import abort
from objexx.IndexRange import IndexRange


struct Checker:
    var test: String
    var checks: Int
    var failures: Int
    var tests: Int
    var failed_tests: Int
    var test_failed: Bool
    var verbose: Bool

    def __init__(out self):
        self.test = ""
        self.checks = 0
        self.failures = 0
        self.tests = 0
        self.failed_tests = 0
        self.test_failed = False
        from std.os import getenv
        self.verbose = getenv("CHECK_VERBOSE") != ""

    def begin(mut self, name: String):
        self.end()
        self.test = name
        if self.verbose:
            print("[", name, "]")
        self.tests += 1
        self.test_failed = False

    def end(mut self):
        if self.test_failed:
            self.failed_tests += 1
        self.test_failed = False

    def _fail(mut self, what: String):
        self.failures += 1
        self.test_failed = True
        print("FAIL [", self.test, "]", what)

    def true(mut self, c: Bool, what: String = ""):
        self.checks += 1
        if not c:
            self._fail("expected true: " + what)

    def false(mut self, c: Bool, what: String = ""):
        self.checks += 1
        if c:
            self._fail("expected false: " + what)

    def eq(mut self, e: Int, a: Int, what: String = ""):
        self.checks += 1
        if e != a:
            self._fail(String(e) + " != " + String(a) + " " + what)

    def eq(mut self, e: UInt64, a: UInt64, what: String = ""):
        self.checks += 1
        if e != a:
            self._fail(String(e) + " != " + String(a) + " " + what)

    def eq[dt: DType](mut self, e: Scalar[dt], a: Scalar[dt], what: String = ""):
        self.checks += 1
        if e != a:
            self._fail(String(e) + " != " + String(a) + " " + what)

    def eq(mut self, e: String, a: String, what: String = ""):
        self.checks += 1
        if e != a:
            self._fail("'" + e + "' != '" + a + "' " + what)

    def eq(mut self, e: IndexRange, a: IndexRange, what: String = ""):
        self.checks += 1
        if e != a:
            self._fail(
                "IR(" + String(e.l()) + "," + String(e.u()) + ") != IR(" + String(a.l()) + "," + String(a.u()) + ") " + what
            )

    def ne(mut self, e: Int, a: Int, what: String = ""):
        self.checks += 1
        if e == a:
            self._fail(String(e) + " == " + String(a) + " " + what)

    def ne(mut self, e: String, a: String, what: String = ""):
        self.checks += 1
        if e == a:
            self._fail("'" + e + "' == '" + a + "' " + what)

    def finish(mut self, suite: String):
        self.end()
        print(suite, ": tests", self.tests, "passed", self.tests - self.failed_tests, "checks", self.checks, "failed", self.failures)
        if self.failures > 0:
            abort("test failures")


# { 1, 2, 3 } initializer lists of int and double
def il(*v: Int) -> List[Int32]:
    var r = List[Int32]()
    for x in v:
        r.append(Int32(x))
    return r^


def dl(*v: Float64) -> List[Float64]:
    var r = List[Float64]()
    for x in v:
        r.append(x)
    return r^

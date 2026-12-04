from std.python import Python

def main() raises:
    var sys = Python.import_module("sys")
    print(sys.executable, sys.version)
    var b = Python.import_module("builtins")
    print(b.eval("sum(x * x for x in range(10))"))

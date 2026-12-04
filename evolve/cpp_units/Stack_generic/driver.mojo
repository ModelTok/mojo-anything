from unit import Stack


def main() raises:
    var s = Stack[Int]()
    s.push(1)
    s.push(2)
    s.push(3)
    print(s.pop())
    print(s.top())
    print(s.size())
    var t = Stack[String]()
    t.push("x")
    t.push("y")
    print(t.pop())
    print(t.size())
    try:
        var e = Stack[Int]()
        _ = e.pop()
        print("no")
    except:
        print("raised")

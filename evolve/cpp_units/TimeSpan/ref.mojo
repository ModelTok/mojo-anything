def _quot(a: Int, b: Int) -> Int:
    var q = a // b
    if q < 0 and q * b != a:
        q += 1
    return q


struct TimeSpan(Copyable, Movable):
    var secs: Int

    def __init__(out self, h: Int, m: Int, s: Int):
        self.secs = h * 3600 + m * 60 + s

    def __add__(self, o: TimeSpan) -> TimeSpan:
        return TimeSpan(0, 0, self.secs + o.secs)

    def __sub__(self, o: TimeSpan) -> TimeSpan:
        return TimeSpan(0, 0, self.secs - o.secs)

    def __mul__(self, n: Int) -> TimeSpan:
        return TimeSpan(0, 0, self.secs * n)

    def __lt__(self, o: TimeSpan) -> Bool:
        return self.secs < o.secs

    def __eq__(self, o: TimeSpan) -> Bool:
        return self.secs == o.secs

    def hours(self) -> Int:
        return _quot(self.secs, 3600)

    def minutes(self) -> Int:
        var m = _quot(self.secs, 60)
        return m - _quot(m, 60) * 60

    def seconds(self) -> Int:
        return self.secs - _quot(self.secs, 60) * 60

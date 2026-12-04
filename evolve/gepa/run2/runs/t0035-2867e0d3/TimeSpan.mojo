struct TimeSpan(Copyable, Movable):
    var secs: Int

    def __init__(out self, h: Int, m: Int, s: Int):
        self.secs = h * 3600 + m * 60 + s

    def __add__(self, o: TimeSpan) -> TimeSpan:
        var r = TimeSpan(0, 0, 0)
        r.secs = self.secs + o.secs
        return r^

    def __sub__(self, o: TimeSpan) -> TimeSpan:
        var r = TimeSpan(0, 0, 0)
        r.secs = self.secs - o.secs
        return r^

    def __mul__(self, n: Int) -> TimeSpan:
        var r = TimeSpan(0, 0, 0)
        r.secs = self.secs * n
        return r^

    def __lt__(self, o: TimeSpan) -> Bool:
        return self.secs < o.secs

    def __eq__(self, o: TimeSpan) -> Bool:
        return self.secs == o.secs

    def hours(self) -> Int:
        return self.secs // 3600 if self.secs >= 0 else -((-self.secs) // 3600)

    def minutes(self) -> Int:
        var q = self.secs // 60 if self.secs >= 0 else -((-self.secs) // 60)
        return q % 60 if q >= 0 else -((-q) % 60)

    def seconds(self) -> Int:
        return self.secs % 60 if self.secs >= 0 else -((-self.secs) % 60)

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
        return self._trunc_div(self.secs, 3600)

    def minutes(self) -> Int:
        return self._trunc_mod(self._trunc_div(self.secs, 60), 60)

    def seconds(self) -> Int:
        return self._trunc_mod(self.secs, 60)

    def _trunc_div(self, a: Int, b: Int) -> Int:
        var q = a // b
        if a < 0 and q * b != a:
            q += 1
        return q

    def _trunc_mod(self, a: Int, b: Int) -> Int:
        return a - self._trunc_div(a, b) * b

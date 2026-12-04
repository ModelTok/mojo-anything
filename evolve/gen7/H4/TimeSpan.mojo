@fieldwise_init
struct TimeSpan(Copyable, Movable):
    var secs: Int

    def __init__(out self, h: Int, m: Int, s: Int):
        self.secs = h * 3600 + m * 60 + s

    def __add__(self, other: TimeSpan) -> TimeSpan:
        return TimeSpan(0, 0, self.secs + other.secs)

    def __sub__(self, other: TimeSpan) -> TimeSpan:
        return TimeSpan(0, 0, self.secs - other.secs)

    def __mul__(self, n: Int) -> TimeSpan:
        return TimeSpan(0, 0, self.secs * n)

    def __lt__(self, other: TimeSpan) -> Bool:
        return self.secs < other.secs

    def __eq__(self, other: TimeSpan) -> Bool:
        return self.secs == other.secs

    def hours(self) -> Int:
        return self.secs // 3600 if self.secs >= 0 else -((-self.secs) // 3600)

    def minutes(self) -> Int:
        var h = self.hours()
        return (self.secs - h * 3600) // 60 if self.secs >= 0 else -((-(self.secs - h * 3600)) // 60)

    def seconds(self) -> Int:
        var h = self.hours()
        var m = self.minutes()
        return self.secs - h * 3600 - m * 60

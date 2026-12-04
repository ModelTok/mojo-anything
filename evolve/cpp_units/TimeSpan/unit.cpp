struct TimeSpan {
    long secs;
    TimeSpan(long h, long m, long s) : secs(h*3600 + m*60 + s) {}
    TimeSpan operator+(const TimeSpan& o) const { TimeSpan r(0,0,0); r.secs = secs + o.secs; return r; }
    TimeSpan operator-(const TimeSpan& o) const { TimeSpan r(0,0,0); r.secs = secs - o.secs; return r; }
    TimeSpan operator*(long n) const { TimeSpan r(0,0,0); r.secs = secs * n; return r; }
    bool operator<(const TimeSpan& o) const { return secs < o.secs; }
    bool operator==(const TimeSpan& o) const { return secs == o.secs; }
    long hours() const { return secs / 3600; }
    long minutes() const { return (secs / 60) % 60; }
    long seconds() const { return secs % 60; }
};

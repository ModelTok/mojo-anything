# time: Time Functions (ObjexxFCL/time.hh, time.cc)
#
# The C library calls the C++ makes (std::time, std::localtime, std::mktime, timegm,
# std::chrono::system_clock::now) are reached through external_call to the same libc.
# localtime/mktime/timegm work on a struct tm buffer (glibc x86-64 layout: 9 ints, then
# tm_gmtoff and tm_zone; 56 bytes).

from std.ffi import external_call
from .Array1D import Array1D
from .Optional import ObjexxFCL__Optional


def _tm_field(tm: List[Int32], i: Int) -> Int32:
    # tm_sec 0, tm_min 1, tm_hour 2, tm_mday 3, tm_mon 4, tm_year 5, ...
    return tm[i]


def _localtime(t: Int64) -> List[Int32]:
    var tm = List[Int32](length=16, fill=0)
    var tt = List[Int64](length=1, fill=t)
    _ = external_call["localtime_r", Int](tt.unsafe_ptr(), tm.unsafe_ptr())
    return tm^


def _zero_pad(v: Int, w: Int) -> String:
    # std::setfill( '0' ) << std::setw( w ) << v  (v >= 0 here)
    var s = String(v)
    while s.byte_length() < w:
        s = "0" + s
    return s^


# Time Zone Offset in Seconds
def time_zone_offset_seconds() -> Int32:
    var current_time = external_call["time", Int64](Int64(0))
    var tm1 = _localtime(current_time)
    var ltime = external_call["mktime", Int64](tm1.unsafe_ptr())  # Local
    var tm2 = _localtime(current_time)
    var gtime = external_call["timegm", Int64](tm2.unsafe_ptr())  # UTC
    return (gtime - ltime).cast[DType.int32]()


# Current Date and Time
def date_and_time(
    date: ObjexxFCL__Optional[String] = ObjexxFCL__Optional[String](),
    time: ObjexxFCL__Optional[String] = ObjexxFCL__Optional[String](),
    zone: ObjexxFCL__Optional[String] = ObjexxFCL__Optional[String](),
    values: ObjexxFCL__Optional[Array1D[Int32]] = ObjexxFCL__Optional[Array1D[Int32]](),
):
    # system_clock::now(): clock_gettime( CLOCK_REALTIME )
    var ts = List[Int64](length=2, fill=0)
    _ = external_call["clock_gettime", Int32](Int32(0), ts.unsafe_ptr())
    var ms = Int((ts[0] * 1000 + ts[1] // 1000000) % 1000)  # msec
    var current_time = ts[0]
    var timeinfo = _localtime(current_time)
    var DD = Int(_tm_field(timeinfo, 3))  # Day of month: 1-31
    var MM = Int(_tm_field(timeinfo, 4)) + 1  # Month of year: 1-12
    var YY = Int(_tm_field(timeinfo, 5)) + 1900  # Year
    if date.present():
        date.__assign__(_zero_pad(YY, 4) + _zero_pad(MM, 2) + _zero_pad(DD, 2))
    var hh = Int(_tm_field(timeinfo, 2))
    var mm = Int(_tm_field(timeinfo, 1))
    var ss = Int(_tm_field(timeinfo, 0))
    if time.present():
        time.__assign__(_zero_pad(hh, 2) + _zero_pad(mm, 2) + _zero_pad(ss, 2) + "." + _zero_pad(ms, 3))
    var zs = Int(time_zone_offset_seconds())
    if zone.present():
        var zh = abs(zs) // 3600
        var zm = (abs(zs) - (zh * 3600)) // 60
        zone.__assign__(("+" if zs >= 0 else "-") + _zero_pad(zh, 2) + _zero_pad(zm, 2))
    if values.present():
        debug_assert((values().l() <= 1) and (values().u() >= 8))
        values()[1] = Int32(YY)
        values()[2] = Int32(MM)
        values()[3] = Int32(DD)
        # zs / 60 truncates toward zero in C++
        var q = zs // 60
        if (zs % 60 != 0) and (zs < 0):
            q += 1
        values()[4] = Int32(q)
        values()[5] = Int32(hh)
        values()[6] = Int32(mm)
        values()[7] = Int32(ss)
        values()[8] = Int32(ms)

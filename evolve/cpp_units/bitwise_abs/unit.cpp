long bitwise_abs(long n){ long mask = n >> 63; return (n + mask) ^ mask; }

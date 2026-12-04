bool is_even(long n);
bool is_odd(long n){ if(n==0) return false; return is_even(n-1); }
bool is_even(long n){ if(n==0) return true; return is_odd(n-1); }

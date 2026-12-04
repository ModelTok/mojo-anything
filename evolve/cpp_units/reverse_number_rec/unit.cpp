long rev_helper(long n, long acc){ if(n==0) return acc; return rev_helper(n/10, acc*10 + n%10); } long reverse_number_rec(long n){ return rev_helper(n, 0); }

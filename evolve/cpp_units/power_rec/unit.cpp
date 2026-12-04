long power_rec(long base, long exp){ if(exp==0) return 1; return base*power_rec(base, exp-1); }

long gcd3(long a, long b){ while(b!=0){ long t=b; b=a%b; a=t; } return a; }
long reduce_num(long num, long den){ long g=gcd3(num<0?-num:num, den<0?-den:den); if(g==0) return num; return num/g; }

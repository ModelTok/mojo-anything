long dispatch_op(int op, long a, long b){ switch(op){ case 0: return a+b; case 1: return a-b; case 2: return a*b; case 3: return (b!=0)? a/b : 0; default: return -1; } }

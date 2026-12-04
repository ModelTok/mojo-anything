long int_pow(long base, long exp){
  if(exp==0) return 1;
  long half=int_pow(base, exp/2);
  if(exp%2==0) return half*half;
  return half*half*base;
}

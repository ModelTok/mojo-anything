; ModuleID = 'raises.mojo'
source_filename = "raises.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local { i1, double } @ep_r(double noundef %0, ptr noalias noundef nonnull %1) #0 {
  %3 = fsub contract double %0, 3.200000e+01
  %4 = fmul contract double %3, 5.000000e+00
  %5 = fdiv double %4, 9.000000e+00
  %6 = insertvalue { i1, double } { i1 false, double undef }, double %5, 1
  ret { i1, double } %6
}

attributes #0 = { "target-cpu"="znver2" "target-features"="+adx,+aes,+avx,+avx2,+bmi,+bmi2,+clflushopt,+clwb,+clzero,+crc32,+cx16,+cx8,+f16c,+fma,+fsgsbase,+fxsr,+lzcnt,+mmx,+movbe,+pclmul,+popcnt,+prfchw,+rdpid,+rdrnd,+rdseed,+sahf,+sha,+sse,+sse2,+sse3,+sse4.1,+sse4.2,+sse4a,+ssse3,+x87,+xsave,+xsavec,+xsaveopt,+xsaves,-mwaitx,-rdpru,-wbnoinvd" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

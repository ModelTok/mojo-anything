; ModuleID = 'PsyHFnTdbW_fast.orig.mojo'
source_filename = "PsyHFnTdbW_fast.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_PsyHFnTdbW_fast(double noundef %0, double noundef %1) #0 {
  %3 = fmul double %0, 1.004840e+03
  %4 = fmul double %0, 1.858950e+03
  %5 = fadd double %4, 2.500940e+06
  %6 = fmul double %1, %5
  %7 = fadd double %3, %6
  ret double %7
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

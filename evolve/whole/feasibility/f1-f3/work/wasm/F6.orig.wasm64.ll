; ModuleID = 'F6.orig.mojo'
source_filename = "F6.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_F6(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6) #0 {
  %8 = fmul double %0, %6
  %9 = fadd double %5, %8
  %10 = fmul double %0, %9
  %11 = fadd double %4, %10
  %12 = fmul double %0, %11
  %13 = fadd double %3, %12
  %14 = fmul double %0, %13
  %15 = fadd double %2, %14
  %16 = fmul double %0, %15
  %17 = fadd double %1, %16
  ret double %17
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

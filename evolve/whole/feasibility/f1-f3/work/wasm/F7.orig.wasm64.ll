; ModuleID = 'F7.orig.mojo'
source_filename = "F7.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_F7(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7) #0 {
  %9 = fmul double %0, %7
  %10 = fadd double %6, %9
  %11 = fmul double %0, %10
  %12 = fadd double %5, %11
  %13 = fmul double %0, %12
  %14 = fadd double %4, %13
  %15 = fmul double %0, %14
  %16 = fadd double %3, %15
  %17 = fmul double %0, %16
  %18 = fadd double %2, %17
  %19 = fmul double %0, %18
  %20 = fadd double %1, %19
  %21 = fdiv double %20, 1.000000e+10
  ret double %21
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'InterpolateBetweenFourValues.orig.mojo'
source_filename = "InterpolateBetweenFourValues.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_InterpolateBetweenFourValues(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7, double noundef %8, double noundef %9) #0 {
  %11 = fsub double %3, %2
  %12 = fsub double %5, %4
  %13 = fmul double %11, %12
  %14 = fdiv double %6, %13
  %15 = fsub double %3, %0
  %16 = fmul double %14, %15
  %17 = fsub double %5, %1
  %18 = fmul double %16, %17
  %19 = fdiv double %8, %13
  %20 = fsub double %0, %2
  %21 = fmul double %19, %20
  %22 = fmul double %21, %17
  %23 = fadd double %18, %22
  %24 = fdiv double %7, %13
  %25 = fmul double %24, %15
  %26 = fsub double %1, %4
  %27 = fmul double %25, %26
  %28 = fadd double %23, %27
  %29 = fdiv double %9, %13
  %30 = fmul double %29, %20
  %31 = fmul double %30, %26
  %32 = fadd double %28, %31
  ret double %32
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

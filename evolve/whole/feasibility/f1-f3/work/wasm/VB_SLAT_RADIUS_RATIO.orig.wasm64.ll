; ModuleID = 'VB_SLAT_RADIUS_RATIO.orig.mojo'
source_filename = "VB_SLAT_RADIUS_RATIO.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_VB_SLAT_RADIUS_RATIO(double noundef %0, double noundef %1) #0 {
  %3 = fmul double %0, %0
  %4 = fmul double %0, 2.000000e+00
  %5 = fcmp ole double %1, 0.000000e+00
  %6 = fcmp ole double %0, 0.000000e+00
  %7 = select i1 %5, i1 true, i1 %6
  br i1 %7, label %8, label %9

8:                                                ; preds = %2
  br label %18

9:                                                ; preds = %2
  %10 = fdiv double %0, 2.001000e+00
  %11 = fcmp olt double %1, %10
  %12 = select i1 %11, double %1, double %10
  %13 = fmul double %4, %12
  %14 = fmul double %12, %12
  %15 = fdiv double %3, 4.000000e+00
  %16 = fadd double %14, %15
  %17 = fdiv double %13, %16
  br label %18

18:                                               ; preds = %8, %9
  %19 = phi double [ %17, %9 ], [ 0.000000e+00, %8 ]
  ret double %19
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

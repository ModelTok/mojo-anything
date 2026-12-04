; ModuleID = '<stdin>'
source_filename = "VB_SLAT_RADIUS_RATIO.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_VB_SLAT_RADIUS_RATIO(double noundef %0, double noundef %1) #0 {
  %3 = fcmp ole double %1, 0.000000e+00
  %4 = fcmp ole double %0, 0.000000e+00
  %5 = or i1 %3, %4
  br i1 %5, label %17, label %6

6:                                                ; preds = %2
  %7 = fdiv double %0, 2.001000e+00
  %8 = fcmp olt double %7, %1
  %9 = select i1 %8, double %7, double %1
  %10 = fmul double %0, 2.000000e+00
  %11 = fmul double %10, %9
  %12 = fmul double %9, %9
  %13 = fmul double %0, %0
  %14 = fmul double %13, 2.500000e-01
  %15 = fadd double %12, %14
  %16 = fdiv double %11, %15
  br label %17

17:                                               ; preds = %2, %6
  %18 = phi double [ %16, %6 ], [ 0.000000e+00, %2 ]
  ret double %18
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'VB_SLAT_RADIUS_RATIO.orig.mojo'
source_filename = "VB_SLAT_RADIUS_RATIO.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_VB_SLAT_RADIUS_RATIO(double noundef %0, double noundef %1) #0 {
  %3 = fcmp ole double %1, 0.000000e+00
  %4 = fcmp ole double %0, 0.000000e+00
  %5 = select i1 %3, i1 true, i1 %4
  br i1 %5, label %6, label %7

6:                                                ; preds = %2
  br label %18

7:                                                ; preds = %2
  %8 = fdiv double %0, 2.001000e+00
  %9 = fcmp olt double %8, %1
  %10 = select i1 %9, double %8, double %1
  %11 = fmul double %0, 2.000000e+00
  %12 = fmul double %11, %10
  %13 = fmul double %10, %10
  %14 = fmul double %0, %0
  %15 = fdiv double %14, 4.000000e+00
  %16 = fadd double %13, %15
  %17 = fdiv double %12, %16
  br label %18

18:                                               ; preds = %6, %7
  %19 = phi double [ %17, %7 ], [ 0.000000e+00, %6 ]
  ret double %19
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

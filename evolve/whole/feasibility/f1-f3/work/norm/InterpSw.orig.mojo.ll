; ModuleID = '<stdin>'
source_filename = "InterpSw.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_InterpSw(double noundef %0, double noundef %1, double noundef %2) #0 {
  %4 = fcmp olt double %0, 0.000000e+00
  br i1 %4, label %8, label %5

5:                                                ; preds = %3
  %6 = fcmp ogt double %0, 1.000000e+00
  br i1 %6, label %7, label %8

7:                                                ; preds = %5
  br label %8

8:                                                ; preds = %5, %3, %7
  %9 = phi double [ 1.000000e+00, %7 ], [ 0.000000e+00, %3 ], [ %0, %5 ]
  %10 = fsub double 1.000000e+00, %9
  %11 = fmul double %10, %1
  %12 = fmul double %9, %2
  %13 = fadd double %11, %12
  ret double %13
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

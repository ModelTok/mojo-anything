; ModuleID = 'InterpSw.orig.mojo'
source_filename = "InterpSw.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_InterpSw(double noundef %0, double noundef %1, double noundef %2) #0 {
  %4 = fcmp olt double %0, 0.000000e+00
  br i1 %4, label %5, label %8

5:                                                ; preds = %3
  br label %12

6:                                                ; preds = %8
  %7 = phi double [ %0, %8 ]
  br label %12

8:                                                ; preds = %3
  %9 = fcmp ogt double %0, 1.000000e+00
  br i1 %9, label %10, label %6

10:                                               ; preds = %8
  %11 = phi double [ %0, %8 ]
  br label %12

12:                                               ; preds = %5, %10, %6
  %13 = phi double [ 1.000000e+00, %10 ], [ %7, %6 ], [ 0.000000e+00, %5 ]
  %14 = fsub double 1.000000e+00, %13
  %15 = fmul double %14, %1
  %16 = fmul double %13, %2
  %17 = fadd double %15, %16
  ret double %17
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

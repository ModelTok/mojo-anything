; ModuleID = 'InterpSw.orig.mojo'
source_filename = "InterpSw.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_InterpSw(double noundef %0, double noundef %1, double noundef %2) #0 {
  %4 = fcmp ogt double %0, 1.000000e+00
  %5 = fcmp olt double %0, 0.000000e+00
  br i1 %5, label %6, label %9

6:                                                ; preds = %3
  br label %12

7:                                                ; preds = %9
  %8 = phi double [ %0, %9 ]
  br label %12

9:                                                ; preds = %3
  br i1 %4, label %10, label %7

10:                                               ; preds = %9
  %11 = phi double [ %0, %9 ]
  br label %12

12:                                               ; preds = %6, %10, %7
  %13 = phi double [ 1.000000e+00, %10 ], [ %8, %7 ], [ 0.000000e+00, %6 ]
  %14 = fsub double 1.000000e+00, %13
  %15 = fmul double %14, %1
  %16 = fmul double %13, %2
  %17 = fadd double %15, %16
  ret double %17
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

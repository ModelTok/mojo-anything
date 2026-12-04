; ModuleID = 'SafeDivide.orig.mojo'
source_filename = "SafeDivide.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_SafeDivide(double noundef %0, double noundef %1) #0 {
  %3 = fcmp oge double %1, 0.000000e+00
  %4 = select i1 %3, double 1.000000e-10, double -1.000000e-10
  %5 = call double @llvm.fabs.f64(double %1)
  %6 = fcmp oge double %5, 1.000000e-10
  br i1 %6, label %7, label %9

7:                                                ; preds = %2
  %8 = fdiv double %0, %1
  br label %11

9:                                                ; preds = %2
  %10 = fdiv double %0, %4
  br label %11

11:                                               ; preds = %7, %9
  %12 = phi double [ %10, %9 ], [ %8, %7 ]
  ret double %12
}

; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fabs.f64(double) #1

attributes #0 = { nounwind }
attributes #1 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

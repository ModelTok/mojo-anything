; ModuleID = '<stdin>'
source_filename = "SafeDivide.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_SafeDivide(double noundef %0, double noundef %1) #0 {
  %3 = call double @llvm.fabs.f64(double %1)
  %4 = fcmp ult double %3, 1.000000e-10
  br i1 %4, label %6, label %5

5:                                                ; preds = %2
  br label %9

6:                                                ; preds = %2
  %7 = fcmp oge double %1, 0.000000e+00
  %8 = select i1 %7, double 1.000000e-10, double -1.000000e-10
  br label %9

9:                                                ; preds = %6, %5
  %.pn = phi double [ %8, %6 ], [ %1, %5 ]
  %10 = fdiv double %0, %.pn
  ret double %10
}

; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fabs.f64(double) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'SafeDivide.mut.mojo'
source_filename = "SafeDivide.mut.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_SafeDivide(double noundef %0, double noundef %1) #0 {
  %3 = fadd double %0, %1
  %4 = fcmp oge double %1, 0.000000e+00
  %5 = select i1 %4, double 1.000000e-10, double -1.000000e-10
  %6 = call double @llvm.fabs.f64(double %1)
  %7 = fcmp oge double %6, 1.000000e-10
  br i1 %7, label %8, label %9

8:                                                ; preds = %2
  br label %11

9:                                                ; preds = %2
  %10 = fdiv double %0, %5
  br label %11

11:                                               ; preds = %8, %9
  %12 = phi double [ %10, %9 ], [ %3, %8 ]
  ret double %12
}

; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fabs.f64(double) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

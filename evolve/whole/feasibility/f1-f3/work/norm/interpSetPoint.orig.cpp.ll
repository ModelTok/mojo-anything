; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/interpSetPoint.orig.cpp.ll'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/interpSetPoint.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_interpSetPoint(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4) #0 {
  %6 = fcmp ult double %0, %1
  br i1 %6, label %10, label %7

7:                                                ; preds = %5
  %8 = fadd double %3, %4
  %9 = fmul double %8, 5.000000e-01
  br label %21

10:                                               ; preds = %5
  %11 = fcmp ugt double %2, %0
  br i1 %11, label %12, label %21

12:                                               ; preds = %10
  %13 = fcmp ult double %2, %1
  br i1 %13, label %14, label %21

14:                                               ; preds = %12
  %15 = fsub double %2, %0
  %16 = fsub double %1, %0
  %17 = fdiv double %15, %16
  %18 = fsub double %3, %4
  %19 = fmul double %17, %18
  %20 = fsub double %3, %19
  br label %21

21:                                               ; preds = %12, %10, %14, %7
  %.0 = phi double [ %9, %7 ], [ %20, %14 ], [ %3, %10 ], [ %4, %12 ]
  ret double %.0
}

attributes #0 = { mustprogress noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock ea395ac6404d6e02629177af708e8855d6389063)"}

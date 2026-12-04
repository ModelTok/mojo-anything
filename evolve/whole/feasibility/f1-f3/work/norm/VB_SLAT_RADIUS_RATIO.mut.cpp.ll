; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/VB_SLAT_RADIUS_RATIO.mut.cpp.ll'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/VB_SLAT_RADIUS_RATIO.mut.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

$_Z3mindd = comdat any

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_VB_SLAT_RADIUS_RATIO(double noundef %0, double noundef %1) #0 {
  %3 = fcmp ole double %1, 0.000000e+00
  %4 = fcmp ole double %0, 0.000000e+00
  %or.cond = or i1 %3, %4
  br i1 %or.cond, label %15, label %5

5:                                                ; preds = %2
  %6 = fdiv double %0, 2.001000e+00
  %7 = call noundef double @_Z3mindd(double noundef %1, double noundef %6)
  %8 = fmul double %0, 2.000000e+00
  %9 = fmul double %8, %7
  %10 = fmul double %7, %7
  %11 = fmul double %0, %0
  %12 = fmul double %11, 2.500000e-01
  %13 = fsub double %10, %12
  %14 = fdiv double %9, %13
  br label %15

15:                                               ; preds = %2, %5
  %.0 = phi double [ %14, %5 ], [ 0.000000e+00, %2 ]
  ret double %.0
}

; Function Attrs: mustprogress noinline nounwind uwtable
define linkonce_odr dso_local noundef double @_Z3mindd(double noundef %0, double noundef %1) #0 comdat {
  %3 = fcmp olt double %0, %1
  %. = select i1 %3, double %0, double %1
  ret double %.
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

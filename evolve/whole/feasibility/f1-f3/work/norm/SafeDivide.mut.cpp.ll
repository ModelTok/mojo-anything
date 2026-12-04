; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/SafeDivide.mut.cpp.ll'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/SafeDivide.mut.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

$_ZSt3absd = comdat any

$_Z4signdd = comdat any

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_SafeDivide(double noundef %0, double noundef %1) #0 {
  %3 = call noundef double @_ZSt3absd(double noundef %1)
  %4 = fcmp ult double %3, 1.000000e-10
  br i1 %4, label %7, label %5

5:                                                ; preds = %2
  %6 = fadd double %0, %1
  br label %10

7:                                                ; preds = %2
  %8 = call noundef double @_Z4signdd(double noundef 1.000000e-10, double noundef %1)
  %9 = fdiv double %0, %8
  br label %10

10:                                               ; preds = %7, %5
  %.0 = phi double [ %6, %5 ], [ %9, %7 ]
  ret double %.0
}

; Function Attrs: mustprogress noinline nounwind uwtable
define linkonce_odr dso_local noundef double @_ZSt3absd(double noundef %0) #0 comdat {
  %2 = call double @llvm.fabs.f64(double %0)
  ret double %2
}

; Function Attrs: mustprogress noinline nounwind uwtable
define linkonce_odr dso_local noundef double @_Z4signdd(double noundef %0, double noundef %1) #0 comdat {
  %3 = fcmp ult double %1, 0.000000e+00
  br i1 %3, label %6, label %4

4:                                                ; preds = %2
  %5 = call noundef double @_ZSt3absd(double noundef %0)
  br label %9

6:                                                ; preds = %2
  %7 = call noundef double @_ZSt3absd(double noundef %0)
  %8 = fneg double %7
  br label %9

9:                                                ; preds = %6, %4
  %10 = phi double [ %5, %4 ], [ %8, %6 ]
  ret double %10
}

; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fabs.f64(double) #1

attributes #0 = { mustprogress noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock ea395ac6404d6e02629177af708e8855d6389063)"}

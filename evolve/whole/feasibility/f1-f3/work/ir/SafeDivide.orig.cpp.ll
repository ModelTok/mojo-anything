; ModuleID = 'evolve/whole/feasibility/f1-f3/work/cpp/SafeDivide.orig.cpp'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/SafeDivide.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

$_ZSt3absd = comdat any

$_Z4signdd = comdat any

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_SafeDivide(double noundef %0, double noundef %1) #0 {
  %3 = alloca double, align 8
  %4 = alloca double, align 8
  %5 = alloca double, align 8
  %6 = alloca double, align 8
  store double %0, ptr %4, align 8
  store double %1, ptr %5, align 8
  store double 1.000000e-10, ptr %6, align 8
  %7 = load double, ptr %5, align 8
  %8 = call noundef double @_ZSt3absd(double noundef %7)
  %9 = fcmp oge double %8, 1.000000e-10
  br i1 %9, label %10, label %14

10:                                               ; preds = %2
  %11 = load double, ptr %4, align 8
  %12 = load double, ptr %5, align 8
  %13 = fdiv double %11, %12
  store double %13, ptr %3, align 8
  br label %19

14:                                               ; preds = %2
  %15 = load double, ptr %4, align 8
  %16 = load double, ptr %5, align 8
  %17 = call noundef double @_Z4signdd(double noundef 1.000000e-10, double noundef %16)
  %18 = fdiv double %15, %17
  store double %18, ptr %3, align 8
  br label %19

19:                                               ; preds = %14, %10
  %20 = load double, ptr %3, align 8
  ret double %20
}

; Function Attrs: mustprogress noinline nounwind uwtable
define linkonce_odr dso_local noundef double @_ZSt3absd(double noundef %0) #0 comdat {
  %2 = alloca double, align 8
  store double %0, ptr %2, align 8
  %3 = load double, ptr %2, align 8
  %4 = call double @llvm.fabs.f64(double %3)
  ret double %4
}

; Function Attrs: mustprogress noinline nounwind uwtable
define linkonce_odr dso_local noundef double @_Z4signdd(double noundef %0, double noundef %1) #0 comdat {
  %3 = alloca double, align 8
  %4 = alloca double, align 8
  store double %0, ptr %3, align 8
  store double %1, ptr %4, align 8
  %5 = load double, ptr %4, align 8
  %6 = fcmp oge double %5, 0.000000e+00
  br i1 %6, label %7, label %10

7:                                                ; preds = %2
  %8 = load double, ptr %3, align 8
  %9 = call noundef double @_ZSt3absd(double noundef %8)
  br label %14

10:                                               ; preds = %2
  %11 = load double, ptr %3, align 8
  %12 = call noundef double @_ZSt3absd(double noundef %11)
  %13 = fneg double %12
  br label %14

14:                                               ; preds = %10, %7
  %15 = phi double [ %9, %7 ], [ %13, %10 ]
  ret double %15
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

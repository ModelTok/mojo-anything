; ModuleID = 'evolve/whole/feasibility/f1-f3/work/cpp/VB_SLAT_RADIUS_RATIO.orig.cpp'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/VB_SLAT_RADIUS_RATIO.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

$_Z3mindd = comdat any

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_VB_SLAT_RADIUS_RATIO(double noundef %0, double noundef %1) #0 {
  %3 = alloca double, align 8
  %4 = alloca double, align 8
  %5 = alloca double, align 8
  %6 = alloca double, align 8
  store double %0, ptr %4, align 8
  store double %1, ptr %5, align 8
  %7 = load double, ptr %5, align 8
  %8 = fcmp ole double %7, 0.000000e+00
  br i1 %8, label %12, label %9

9:                                                ; preds = %2
  %10 = load double, ptr %4, align 8
  %11 = fcmp ole double %10, 0.000000e+00
  br i1 %11, label %12, label %13

12:                                               ; preds = %9, %2
  store double 0.000000e+00, ptr %3, align 8
  br label %31

13:                                               ; preds = %9
  %14 = load double, ptr %5, align 8
  %15 = load double, ptr %4, align 8
  %16 = fdiv double %15, 2.001000e+00
  %17 = call noundef double @_Z3mindd(double noundef %14, double noundef %16)
  store double %17, ptr %6, align 8
  %18 = load double, ptr %4, align 8
  %19 = fmul double 2.000000e+00, %18
  %20 = load double, ptr %6, align 8
  %21 = fmul double %19, %20
  %22 = load double, ptr %6, align 8
  %23 = load double, ptr %6, align 8
  %24 = fmul double %22, %23
  %25 = load double, ptr %4, align 8
  %26 = load double, ptr %4, align 8
  %27 = fmul double %25, %26
  %28 = fdiv double %27, 4.000000e+00
  %29 = fadd double %24, %28
  %30 = fdiv double %21, %29
  store double %30, ptr %3, align 8
  br label %31

31:                                               ; preds = %13, %12
  %32 = load double, ptr %3, align 8
  ret double %32
}

; Function Attrs: mustprogress noinline nounwind uwtable
define linkonce_odr dso_local noundef double @_Z3mindd(double noundef %0, double noundef %1) #0 comdat {
  %3 = alloca double, align 8
  %4 = alloca double, align 8
  store double %0, ptr %3, align 8
  store double %1, ptr %4, align 8
  %5 = load double, ptr %3, align 8
  %6 = load double, ptr %4, align 8
  %7 = fcmp olt double %5, %6
  br i1 %7, label %8, label %10

8:                                                ; preds = %2
  %9 = load double, ptr %3, align 8
  br label %12

10:                                               ; preds = %2
  %11 = load double, ptr %4, align 8
  br label %12

12:                                               ; preds = %10, %8
  %13 = phi double [ %9, %8 ], [ %11, %10 ]
  ret double %13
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

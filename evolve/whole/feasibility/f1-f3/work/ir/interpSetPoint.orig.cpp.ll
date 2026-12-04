; ModuleID = 'evolve/whole/feasibility/f1-f3/work/cpp/interpSetPoint.orig.cpp'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/interpSetPoint.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_interpSetPoint(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4) #0 {
  %6 = alloca double, align 8
  %7 = alloca double, align 8
  %8 = alloca double, align 8
  %9 = alloca double, align 8
  %10 = alloca double, align 8
  %11 = alloca double, align 8
  store double %0, ptr %7, align 8
  store double %1, ptr %8, align 8
  store double %2, ptr %9, align 8
  store double %3, ptr %10, align 8
  store double %4, ptr %11, align 8
  %12 = load double, ptr %7, align 8
  %13 = load double, ptr %8, align 8
  %14 = fcmp oge double %12, %13
  br i1 %14, label %15, label %20

15:                                               ; preds = %5
  %16 = load double, ptr %10, align 8
  %17 = load double, ptr %11, align 8
  %18 = fadd double %16, %17
  %19 = fmul double 5.000000e-01, %18
  store double %19, ptr %6, align 8
  br label %46

20:                                               ; preds = %5
  %21 = load double, ptr %9, align 8
  %22 = load double, ptr %7, align 8
  %23 = fcmp ole double %21, %22
  br i1 %23, label %24, label %26

24:                                               ; preds = %20
  %25 = load double, ptr %10, align 8
  store double %25, ptr %6, align 8
  br label %46

26:                                               ; preds = %20
  %27 = load double, ptr %9, align 8
  %28 = load double, ptr %8, align 8
  %29 = fcmp oge double %27, %28
  br i1 %29, label %30, label %32

30:                                               ; preds = %26
  %31 = load double, ptr %11, align 8
  store double %31, ptr %6, align 8
  br label %46

32:                                               ; preds = %26
  %33 = load double, ptr %10, align 8
  %34 = load double, ptr %9, align 8
  %35 = load double, ptr %7, align 8
  %36 = fsub double %34, %35
  %37 = load double, ptr %8, align 8
  %38 = load double, ptr %7, align 8
  %39 = fsub double %37, %38
  %40 = fdiv double %36, %39
  %41 = load double, ptr %10, align 8
  %42 = load double, ptr %11, align 8
  %43 = fsub double %41, %42
  %44 = fmul double %40, %43
  %45 = fsub double %33, %44
  store double %45, ptr %6, align 8
  br label %46

46:                                               ; preds = %32, %30, %24, %15
  %47 = load double, ptr %6, align 8
  ret double %47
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

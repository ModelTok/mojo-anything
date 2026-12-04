; ModuleID = 'evolve/whole/feasibility/f1-f3/work/cpp/F7.orig.cpp'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/F7.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_F7(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7) #0 {
  %9 = alloca double, align 8
  %10 = alloca double, align 8
  %11 = alloca double, align 8
  %12 = alloca double, align 8
  %13 = alloca double, align 8
  %14 = alloca double, align 8
  %15 = alloca double, align 8
  %16 = alloca double, align 8
  store double %0, ptr %9, align 8
  store double %1, ptr %10, align 8
  store double %2, ptr %11, align 8
  store double %3, ptr %12, align 8
  store double %4, ptr %13, align 8
  store double %5, ptr %14, align 8
  store double %6, ptr %15, align 8
  store double %7, ptr %16, align 8
  %17 = load double, ptr %10, align 8
  %18 = load double, ptr %9, align 8
  %19 = load double, ptr %11, align 8
  %20 = load double, ptr %9, align 8
  %21 = load double, ptr %12, align 8
  %22 = load double, ptr %9, align 8
  %23 = load double, ptr %13, align 8
  %24 = load double, ptr %9, align 8
  %25 = load double, ptr %14, align 8
  %26 = load double, ptr %9, align 8
  %27 = load double, ptr %15, align 8
  %28 = load double, ptr %9, align 8
  %29 = load double, ptr %16, align 8
  %30 = fmul double %28, %29
  %31 = fadd double %27, %30
  %32 = fmul double %26, %31
  %33 = fadd double %25, %32
  %34 = fmul double %24, %33
  %35 = fadd double %23, %34
  %36 = fmul double %22, %35
  %37 = fadd double %21, %36
  %38 = fmul double %20, %37
  %39 = fadd double %19, %38
  %40 = fmul double %18, %39
  %41 = fadd double %17, %40
  %42 = fdiv double %41, 1.000000e+10
  ret double %42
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

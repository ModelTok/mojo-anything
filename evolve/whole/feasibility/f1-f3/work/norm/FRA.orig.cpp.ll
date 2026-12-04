; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/FRA.orig.cpp.ll'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/FRA.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_FRA(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7, double noundef %8, double noundef %9, double noundef %10, double noundef %11, double noundef %12) #0 {
  %14 = fmul double %4, %0
  %15 = fadd double %3, %14
  %16 = fmul double %5, %0
  %17 = fmul double %16, %0
  %18 = fadd double %15, %17
  %19 = fmul double %7, %0
  %20 = fadd double %6, %19
  %21 = fmul double %19, %0
  %22 = fadd double %20, %21
  %23 = fmul double %10, %0
  %24 = fadd double %9, %23
  %25 = fmul double %23, %0
  %26 = fadd double %24, %25
  %27 = fmul double %12, 9.807000e+00
  %28 = fmul double %27, %12
  %29 = fmul double %28, %2
  %30 = fmul double %29, %1
  %31 = fmul double %30, %1
  %32 = fmul double %31, %1
  %33 = fmul double %32, %22
  %34 = fmul double %26, %18
  %35 = fmul double %34, %0
  %36 = fdiv double %33, %35
  ret double %36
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

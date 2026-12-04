; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/InterpolateBetweenFourValues.orig.cpp.ll'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/InterpolateBetweenFourValues.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_InterpolateBetweenFourValues(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7, double noundef %8, double noundef %9) #0 {
  %11 = fsub double %3, %2
  %12 = fsub double %5, %4
  %13 = fmul double %11, %12
  %14 = fdiv double %6, %13
  %15 = fsub double %3, %0
  %16 = fmul double %14, %15
  %17 = fsub double %5, %1
  %18 = fmul double %16, %17
  %19 = fdiv double %8, %13
  %20 = fsub double %0, %2
  %21 = fmul double %19, %20
  %22 = fmul double %21, %17
  %23 = fadd double %18, %22
  %24 = fdiv double %7, %13
  %25 = fmul double %24, %15
  %26 = fsub double %1, %4
  %27 = fmul double %25, %26
  %28 = fadd double %23, %27
  %29 = fdiv double %9, %13
  %30 = fmul double %29, %20
  %31 = fmul double %30, %26
  %32 = fadd double %28, %31
  ret double %32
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

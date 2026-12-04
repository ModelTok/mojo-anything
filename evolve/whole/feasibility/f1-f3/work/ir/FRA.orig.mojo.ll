; ModuleID = 'FRA.orig.mojo'
source_filename = "FRA.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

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
  %36 = fmul double %35, 1.000000e+00
  %37 = fmul double %36, 1.000000e+00
  %38 = fdiv double %33, %37
  ret double %38
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

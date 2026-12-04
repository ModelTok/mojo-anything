; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/F7.orig.mojo.ll'
source_filename = "F7.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_F7(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7) #0 {
  %9 = fmul double %0, %7
  %10 = fadd double %6, %9
  %11 = fmul double %0, %10
  %12 = fadd double %5, %11
  %13 = fmul double %0, %12
  %14 = fadd double %4, %13
  %15 = fmul double %0, %14
  %16 = fadd double %3, %15
  %17 = fmul double %0, %16
  %18 = fadd double %2, %17
  %19 = fmul double %0, %18
  %20 = fadd double %1, %19
  %21 = fdiv double %20, 1.000000e+10
  ret double %21
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

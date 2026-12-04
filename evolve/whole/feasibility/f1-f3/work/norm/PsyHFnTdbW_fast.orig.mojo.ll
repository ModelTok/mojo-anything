; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/PsyHFnTdbW_fast.orig.mojo.ll'
source_filename = "PsyHFnTdbW_fast.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_PsyHFnTdbW_fast(double noundef %0, double noundef %1) #0 {
  %3 = fmul double %0, 1.004840e+03
  %4 = fmul double %0, 1.858950e+03
  %5 = fadd double %4, 2.500940e+06
  %6 = fmul double %1, %5
  %7 = fadd double %3, %6
  ret double %7
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

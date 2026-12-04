; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/Interp.orig.mojo.ll'
source_filename = "Interp.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_Interp(double noundef %0, double noundef %1, double noundef %2) #0 {
  %4 = fsub double %1, %0
  %5 = fmul double %2, %4
  %6 = fadd double %0, %5
  ret double %6
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

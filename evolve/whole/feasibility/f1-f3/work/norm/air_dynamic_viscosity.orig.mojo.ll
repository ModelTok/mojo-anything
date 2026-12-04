; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/air_dynamic_viscosity.orig.mojo.ll'
source_filename = "air_dynamic_viscosity.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_air_dynamic_viscosity(double noundef %0) #0 {
  %2 = fmul double %0, 4.828000e-08
  %3 = fadd double %2, 1.714320e-05
  ret double %3
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/Fahrenheit2Celsius.orig.mojo.ll'
source_filename = "Fahrenheit2Celsius.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_Fahrenheit2Celsius(double noundef %0) #0 {
  %2 = fadd double %0, -3.200000e+01
  %3 = fmul double %2, 5.000000e+00
  %4 = fdiv double %3, 9.000000e+00
  ret double %4
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

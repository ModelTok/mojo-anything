; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/CalcMitchell.orig.mojo.ll'
source_filename = "CalcMitchell.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_CalcMitchell(double noundef %0, double noundef %1) #0 {
  %3 = call double @pow(double %0, double 6.000000e-01)
  %4 = fmul double %3, 8.600000e+00
  %5 = call double @pow(double %1, double 4.000000e-01)
  %6 = fdiv double %4, %5
  ret double %6
}

declare double @pow(double, double) #0

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(ptr captures(none)) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(ptr captures(none)) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/epexp.orig.mojo.ll'
source_filename = "epexp.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_epexp(double noundef %0, double noundef %1) #0 {
  %3 = fcmp oeq double %1, 0.000000e+00
  br i1 %3, label %7, label %4

4:                                                ; preds = %2
  %5 = fdiv double %0, %1
  %6 = call double @exp(double %5)
  br label %7

7:                                                ; preds = %2, %4
  %8 = phi double [ %6, %4 ], [ 0.000000e+00, %2 ]
  ret double %8
}

declare double @exp(double) #0

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(ptr captures(none)) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(ptr captures(none)) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

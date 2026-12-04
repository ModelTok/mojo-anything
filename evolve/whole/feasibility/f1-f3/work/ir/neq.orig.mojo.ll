; ModuleID = 'neq.orig.mojo'
source_filename = "neq.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define internal double @"neq.orig::libm_fabs(::SIMD[DType.float64, 1])"(double noundef %0) #0 {
  %2 = call double @llvm.fabs.f64(double %0)
  ret double %2
}

define dso_local i1 @ep_neq(double noundef %0, double noundef %1) #0 {
  %3 = fsub double %0, %1
  %4 = tail call double @"neq.orig::libm_fabs(::SIMD[DType.float64, 1])"(double %3)
  %5 = fcmp ogt double %4, 2.000000e+00
  ret i1 %5
}

; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fabs.f64(double) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

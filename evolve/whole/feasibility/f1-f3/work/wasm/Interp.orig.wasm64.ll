; ModuleID = 'Interp.orig.mojo'
source_filename = "Interp.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_Interp(double noundef %0, double noundef %1, double noundef %2) #0 {
  %4 = fsub double %1, %0
  %5 = fmul double %2, %4
  %6 = fadd double %0, %5
  ret double %6
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

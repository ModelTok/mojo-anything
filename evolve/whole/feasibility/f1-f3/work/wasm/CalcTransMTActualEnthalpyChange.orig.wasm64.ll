; ModuleID = 'CalcTransMTActualEnthalpyChange.orig.mojo'
source_filename = "CalcTransMTActualEnthalpyChange.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_CalcTransMTActualEnthalpyChange(double noundef %0, double noundef %1, double noundef %2) #0 {
  %4 = fadd double %1, %2
  %5 = fsub double %0, %4
  ret double %5
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'air_dynamic_viscosity.orig.mojo'
source_filename = "air_dynamic_viscosity.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_air_dynamic_viscosity(double noundef %0) #0 {
  %2 = fmul double %0, 4.828000e-08
  %3 = fadd double %2, 1.714320e-05
  ret double %3
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

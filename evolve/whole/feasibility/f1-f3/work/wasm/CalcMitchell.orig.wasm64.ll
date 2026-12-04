; ModuleID = 'CalcMitchell.orig.mojo'
source_filename = "CalcMitchell.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_CalcMitchell(double noundef %0, double noundef %1) #0 {
  %3 = call double @pow(double %0, double 6.000000e-01)
  %4 = fmul double %3, 8.600000e+00
  %5 = call double @pow(double %1, double 4.000000e-01)
  %6 = fdiv double %4, %5
  ret double %6
}

declare double @pow(double, double) #0

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

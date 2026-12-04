; ModuleID = 'Fahrenheit2Celsius.orig.mojo'
source_filename = "Fahrenheit2Celsius.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_Fahrenheit2Celsius(double noundef %0) #0 {
  %2 = fsub double %0, 3.200000e+01
  %3 = fmul double %2, 5.000000e+00
  %4 = fdiv double %3, 9.000000e+00
  ret double %4
}

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

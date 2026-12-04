; ModuleID = 'CalcSatVapPressFromTempTorr.orig.mojo'
source_filename = "CalcSatVapPressFromTempTorr.orig.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_CalcSatVapPressFromTempTorr(double noundef %0) #0 {
  %2 = fadd double %0, 2.350000e+02
  %3 = fdiv double 0x40AF7C5DB22D0E56, %2
  %4 = fsub double 1.866860e+01, %3
  %5 = call double @exp(double %4)
  ret double %5
}

declare double @exp(double) #0

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

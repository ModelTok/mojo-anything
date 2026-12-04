; ModuleID = 'epexp.mut.mojo'
source_filename = "epexp.mut.mojo"
target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm64-unknown-unknown"

define dso_local double @ep_epexp(double noundef %0, double noundef %1) #0 {
  %3 = fsub double %0, %1
  %4 = fcmp oeq double %1, 0.000000e+00
  br i1 %4, label %5, label %6

5:                                                ; preds = %2
  br label %8

6:                                                ; preds = %2
  %7 = call double @exp(double %3)
  br label %8

8:                                                ; preds = %5, %6
  %9 = phi double [ %7, %6 ], [ 0.000000e+00, %5 ]
  ret double %9
}

declare double @exp(double) #0

attributes #0 = { nounwind }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

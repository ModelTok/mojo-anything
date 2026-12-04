; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/CalcMitchell.orig.cpp.ll'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/CalcMitchell.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_CalcMitchell(double noundef %0, double noundef %1) #0 {
  %3 = call double @pow(double noundef %0, double noundef 6.000000e-01) #2
  %4 = fmul double %3, 8.600000e+00
  %5 = call double @pow(double noundef %1, double noundef 4.000000e-01) #2
  %6 = fdiv double %4, %5
  ret double %6
}

; Function Attrs: nounwind
declare double @pow(double noundef, double noundef) #1

attributes #0 = { mustprogress noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock ea395ac6404d6e02629177af708e8855d6389063)"}

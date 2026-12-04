; ModuleID = '<stdin>'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/VB_SLAT_RADIUS_RATIO.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress nounwind uwtable
define dso_local double @ep_VB_SLAT_RADIUS_RATIO(double noundef %0, double noundef %1) #0 {
  %3 = fcmp ole double %1, 0.000000e+00
  %4 = fcmp ole double %0, 0.000000e+00
  %or.cond = or i1 %3, %4
  br i1 %or.cond, label %14, label %_Z3mindd.exit

_Z3mindd.exit:                                    ; preds = %2
  %5 = fdiv double %0, 2.001000e+00
  %6 = fcmp olt double %1, %5
  %. = select i1 %6, double %1, double %5
  %7 = fmul double %0, 2.000000e+00
  %8 = fmul double %7, %.
  %9 = fmul double %., %.
  %10 = fmul double %0, %0
  %11 = fmul double %10, 2.500000e-01
  %12 = fadd double %9, %11
  %13 = fdiv double %8, %12
  br label %14

14:                                               ; preds = %2, %_Z3mindd.exit
  %.0 = phi double [ %13, %_Z3mindd.exit ], [ 0.000000e+00, %2 ]
  ret double %.0
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(ptr captures(none)) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(ptr captures(none)) #1

attributes #0 = { mustprogress nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock ea395ac6404d6e02629177af708e8855d6389063)"}

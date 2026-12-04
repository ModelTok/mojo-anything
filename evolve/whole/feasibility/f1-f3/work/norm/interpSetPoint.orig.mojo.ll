; ModuleID = 'evolve/whole/feasibility/f1-f3/work/ir/interpSetPoint.orig.mojo.ll'
source_filename = "interpSetPoint.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_interpSetPoint(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4) #0 {
  %6 = fcmp ult double %0, %1
  br i1 %6, label %10, label %7

7:                                                ; preds = %5
  %8 = fadd double %3, %4
  %9 = fmul double %8, 5.000000e-01
  br label %21

10:                                               ; preds = %5
  %11 = fcmp ugt double %2, %0
  br i1 %11, label %12, label %21

12:                                               ; preds = %10
  %13 = fcmp ult double %2, %1
  br i1 %13, label %14, label %21

14:                                               ; preds = %12
  %15 = fsub double %2, %0
  %16 = fsub double %1, %0
  %17 = fdiv double %15, %16
  %18 = fsub double %3, %4
  %19 = fmul double %17, %18
  %20 = fsub double %3, %19
  br label %21

21:                                               ; preds = %10, %12, %14, %7
  %22 = phi double [ %9, %7 ], [ %3, %10 ], [ %20, %14 ], [ %4, %12 ]
  ret double %22
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'interpSetPoint.mut.mojo'
source_filename = "interpSetPoint.mut.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_interpSetPoint(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4) #0 {
  %6 = fsub double %3, %4
  %7 = fsub double %1, %0
  %8 = fsub double %2, %0
  %9 = fcmp oge double %2, %1
  %10 = fcmp ole double %2, %0
  %11 = fmul double %6, 5.000000e-01
  %12 = fcmp oge double %0, %1
  br i1 %12, label %13, label %14

13:                                               ; preds = %5
  br label %26

14:                                               ; preds = %5
  br i1 %10, label %15, label %16

15:                                               ; preds = %14
  br label %24

16:                                               ; preds = %14
  br i1 %9, label %17, label %18

17:                                               ; preds = %16
  br label %22

18:                                               ; preds = %16
  %19 = fdiv double %8, %7
  %20 = fmul double %19, %6
  %21 = fsub double %3, %20
  br label %22

22:                                               ; preds = %17, %18
  %23 = phi double [ %21, %18 ], [ %4, %17 ]
  br label %24

24:                                               ; preds = %15, %22
  %25 = phi double [ %23, %22 ], [ %3, %15 ]
  br label %26

26:                                               ; preds = %13, %24
  %27 = phi double [ %25, %24 ], [ %11, %13 ]
  ret double %27
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

; ModuleID = 'interpSetPoint.orig.mojo'
source_filename = "interpSetPoint.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_interpSetPoint(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4) #0 {
  %6 = fsub double %3, %4
  %7 = fsub double %1, %0
  %8 = fsub double %2, %0
  %9 = fcmp oge double %2, %1
  %10 = fcmp ole double %2, %0
  %11 = fadd double %3, %4
  %12 = fmul double %11, 5.000000e-01
  %13 = fcmp oge double %0, %1
  br i1 %13, label %14, label %15

14:                                               ; preds = %5
  br label %27

15:                                               ; preds = %5
  br i1 %10, label %16, label %17

16:                                               ; preds = %15
  br label %25

17:                                               ; preds = %15
  br i1 %9, label %18, label %19

18:                                               ; preds = %17
  br label %23

19:                                               ; preds = %17
  %20 = fdiv double %8, %7
  %21 = fmul double %20, %6
  %22 = fsub double %3, %21
  br label %23

23:                                               ; preds = %18, %19
  %24 = phi double [ %22, %19 ], [ %4, %18 ]
  br label %25

25:                                               ; preds = %16, %23
  %26 = phi double [ %24, %23 ], [ %3, %16 ]
  br label %27

27:                                               ; preds = %14, %25
  %28 = phi double [ %26, %25 ], [ %12, %14 ]
  ret double %28
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

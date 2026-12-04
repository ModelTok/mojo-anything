; ModuleID = 'interpSetPoint.orig.mojo'
source_filename = "interpSetPoint.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define dso_local double @ep_interpSetPoint(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4) #0 {
  %6 = fcmp oge double %0, %1
  br i1 %6, label %7, label %10

7:                                                ; preds = %5
  %8 = fadd double %3, %4
  %9 = fmul double %8, 5.000000e-01
  br label %27

10:                                               ; preds = %5
  %11 = fcmp ole double %2, %0
  br i1 %11, label %12, label %13

12:                                               ; preds = %10
  br label %25

13:                                               ; preds = %10
  %14 = fcmp oge double %2, %1
  br i1 %14, label %15, label %16

15:                                               ; preds = %13
  br label %23

16:                                               ; preds = %13
  %17 = fsub double %2, %0
  %18 = fsub double %1, %0
  %19 = fdiv double %17, %18
  %20 = fsub double %3, %4
  %21 = fmul double %19, %20
  %22 = fsub double %3, %21
  br label %23

23:                                               ; preds = %15, %16
  %24 = phi double [ %22, %16 ], [ %4, %15 ]
  br label %25

25:                                               ; preds = %12, %23
  %26 = phi double [ %24, %23 ], [ %3, %12 ]
  br label %27

27:                                               ; preds = %7, %25
  %28 = phi double [ %26, %25 ], [ %9, %7 ]
  ret double %28
}

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}

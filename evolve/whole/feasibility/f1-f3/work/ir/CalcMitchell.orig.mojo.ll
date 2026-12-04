; ModuleID = 'CalcMitchell.orig.mojo'
source_filename = "CalcMitchell.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define internal double @"CalcMitchell.orig::libm_pow(::SIMD[DType.float64, 1],::SIMD[DType.float64, 1])"(double noundef %0, double noundef %1) #0 {
  %3 = alloca double, i64 1, align 8
  %4 = alloca double, i64 1, align 8
  call void @llvm.lifetime.end.p0(ptr %4)
  call void @llvm.lifetime.start.p0(ptr %4)
  store double %0, ptr %4, align 8
  call void @llvm.lifetime.end.p0(ptr %3)
  call void @llvm.lifetime.start.p0(ptr %3)
  store double %1, ptr %3, align 8
  br label %5

5:                                                ; preds = %2
  %6 = call double @pow(double %0, double %1)
  br label %7

7:                                                ; preds = %5
  %8 = phi double [ %6, %5 ]
  call void @llvm.lifetime.end.p0(ptr %3)
  call void @llvm.lifetime.end.p0(ptr %4)
  ret double %8
}

define dso_local double @ep_CalcMitchell(double noundef %0, double noundef %1) #0 {
  %3 = tail call double @"CalcMitchell.orig::libm_pow(::SIMD[DType.float64, 1],::SIMD[DType.float64, 1])"(double %0, double 6.000000e-01)
  %4 = fmul double %3, 8.600000e+00
  %5 = tail call double @"CalcMitchell.orig::libm_pow(::SIMD[DType.float64, 1],::SIMD[DType.float64, 1])"(double %1, double 4.000000e-01)
  %6 = fdiv double %4, %5
  ret double %6
}

declare double @pow(double, double) #0

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(ptr captures(none)) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(ptr captures(none)) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}
